import csv
from datetime import date, datetime, timedelta, timezone
import io
import json
from typing import Annotated, Literal
import uuid

from fastapi import APIRouter, Depends, Response
from pydantic import BaseModel, Field, HttpUrl
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.core.db import get_db
from app.core.errors import AppError
from app.modules.auth.deps import current_user
from app.modules.auth.models import User
from app.modules.places.router import _merchant_id

router = APIRouter(prefix="/merchant", tags=["merchant"])
Db = Annotated[Session, Depends(get_db)]
Account = Annotated[User, Depends(current_user)]


def _require_merchant(db: Session, user: User) -> uuid.UUID:
    if user.role not in ("merchant", "admin"):
        raise AppError("forbidden", "Merchant access required", 403)
    mid = _merchant_id(db, user)
    if mid is None:
        # Admin testing merchant endpoints: create/find their own merchant profile
        mid = db.execute(text("SELECT id FROM merchants WHERE owner_user_id=:u AND deleted_at IS NULL LIMIT 1"), {"u": user.id}).scalar()
        if mid is None:
            mid = db.execute(
                text("INSERT INTO merchants(owner_user_id, business_name, email, verification_status) VALUES (:u, :n, :e, 'unverified') RETURNING id"),
                {"u": user.id, "n": user.display_name or "Admin Partner", "e": user.email},
            ).scalar()
            db.commit()
    return mid


# ---- Profile & Verification --------------------------------------------------
class MerchantProfileIn(BaseModel):
    business_name: str = Field(min_length=2, max_length=160)
    tax_code: str | None = Field(default=None, max_length=40)
    phone: str | None = Field(default=None, max_length=30)
    email: str | None = Field(default=None, max_length=120)


class VerificationDocIn(BaseModel):
    kind: Literal["business_license", "storefront_photo", "representative_id", "other"]
    url: HttpUrl


class VerificationIn(BaseModel):
    business_name: str | None = Field(default=None, min_length=2, max_length=160)
    tax_code: str | None = Field(default=None, max_length=40)
    phone: str | None = Field(default=None, max_length=30)
    documents: list[VerificationDocIn] = Field(min_length=1, max_length=10)


@router.get("/profile")
def get_profile(db: Db, user: Account):
    mid = _require_merchant(db, user)
    row = db.execute(
        text("SELECT id, business_name, tax_code, phone, email, verification_status, trust_score, created_at FROM merchants WHERE id=:m"),
        {"m": mid},
    ).mappings().one()
    db.commit()
    return {**dict(row), "id": str(row["id"]), "trust_score": float(row["trust_score"] or 0), "created_at": row["created_at"].isoformat()}


@router.put("/profile")
def update_profile(body: MerchantProfileIn, db: Db, user: Account):
    mid = _require_merchant(db, user)
    db.execute(
        text("UPDATE merchants SET business_name=:b, tax_code=:t, phone=:p, email=:e, updated_at=now() WHERE id=:m"),
        {"b": body.business_name.strip(), "t": body.tax_code, "p": body.phone, "e": body.email, "m": mid},
    )
    db.commit()
    return get_profile(db, user)


@router.get("/verification")
def get_verification(db: Db, user: Account):
    mid = _require_merchant(db, user)
    m = db.execute(text("SELECT verification_status FROM merchants WHERE id=:m"), {"m": mid}).scalar()
    latest = db.execute(
        text("""
            SELECT v.id, v.status, v.reason, v.created_at, v.reviewed_at,
                   COALESCE((SELECT jsonb_agg(jsonb_build_object('kind', d.kind, 'url', d.storage_key)) FROM verification_documents d WHERE d.verification_id=v.id), '[]'::jsonb) AS documents
            FROM merchant_verifications v WHERE v.merchant_id=:m ORDER BY v.created_at DESC LIMIT 1
        """),
        {"m": mid},
    ).mappings().first()
    db.commit()
    return {
        "verification_status": m,
        "latest": {
            **dict(latest),
            "id": str(latest["id"]),
            "created_at": latest["created_at"].isoformat(),
            "reviewed_at": latest["reviewed_at"].isoformat() if latest["reviewed_at"] else None,
        }
        if latest
        else None,
    }


@router.post("/verification", status_code=201)
def submit_verification(body: VerificationIn, db: Db, user: Account):
    mid = _require_merchant(db, user)
    if body.business_name or body.tax_code or body.phone:
        db.execute(
            text("""
                UPDATE merchants SET
                    business_name=COALESCE(:b, business_name),
                    tax_code=COALESCE(:t, tax_code),
                    phone=COALESCE(:p, phone),
                    verification_status='pending',
                    updated_at=now()
                WHERE id=:m
            """),
            {"b": body.business_name, "t": body.tax_code, "p": body.phone, "m": mid},
        )
    else:
        db.execute(text("UPDATE merchants SET verification_status='pending', updated_at=now() WHERE id=:m"), {"m": mid})

    vid = db.execute(
        text("INSERT INTO merchant_verifications(merchant_id, status) VALUES (:m, 'pending') RETURNING id"),
        {"m": mid},
    ).scalar()
    for d in body.documents:
        db.execute(
            text("INSERT INTO verification_documents(verification_id, kind, storage_key) VALUES (:v, :k, :u)"),
            {"v": vid, "k": d.kind, "u": str(d.url)},
        )
    db.commit()
    return get_verification(db, user)


# ---- Overview, Insights & Export (F11) ---------------------------------------
@router.get("/overview")
def overview(db: Db, user: Account):
    mid = _require_merchant(db, user)
    m = db.execute(text("SELECT verification_status FROM merchants WHERE id=:m"), {"m": mid}).scalar()
    since = date.today() - timedelta(days=30)
    totals = db.execute(
        text("""
            SELECT COALESCE(sum(s.impressions),0)::int AS impressions,
                   COALESCE(sum(s.views),0)::int AS views,
                   COALESCE(sum(s.saves),0)::int AS saves,
                   COALESCE(sum(s.adds),0)::int AS adds,
                   COALESCE(sum(s.bookings),0)::int AS bookings,
                   COALESCE(sum(s.revenue),0)::bigint AS revenue
            FROM poi_stats_daily s
            JOIN pois p ON p.id=s.poi_id
            WHERE p.merchant_id=:m AND p.deleted_at IS NULL AND s.date >= :since
        """),
        {"m": mid, "since": since},
    ).mappings().one()
    trend = [
        {"date": r["date"].isoformat(), "views": r["views"], "saves": r["saves"], "adds": r["adds"]}
        for r in db.execute(
            text("""
                SELECT s.date, COALESCE(sum(s.views),0)::int AS views, COALESCE(sum(s.saves),0)::int AS saves, COALESCE(sum(s.adds),0)::int AS adds
                FROM poi_stats_daily s
                JOIN pois p ON p.id=s.poi_id
                WHERE p.merchant_id=:m AND p.deleted_at IS NULL AND s.date >= :since
                GROUP BY s.date ORDER BY s.date
            """),
            {"m": mid, "since": since},
        ).mappings()
    ]
    db.commit()
    return {"verification_status": m, "totals": dict(totals), "trend": trend}


@router.get("/insights")
def insights(db: Db, user: Account):
    mid = _require_merchant(db, user)
    pois = db.execute(
        text("""
            SELECT p.id, tv.name,
                   (SELECT count(*) FROM poi_media pm WHERE pm.poi_id=p.id) AS photo_count,
                   (SELECT count(*) FROM poi_hours ph WHERE ph.poi_id=p.id AND NOT ph.is_closed AND ph.weekday=0) AS sunday_open,
                   (SELECT count(*) FROM poi_amenities pa WHERE pa.poi_id=p.id AND pa.amenity_code IN ('kid_chair','stroller_ok')) AS family_amenities
            FROM pois p
            LEFT JOIN poi_translations tv ON tv.poi_id=p.id AND tv.lang='vi'
            WHERE p.merchant_id=:m AND p.deleted_at IS NULL
        """),
        {"m": mid},
    ).mappings().all()
    tips: list[dict] = []
    for p in pois:
        name = p["name"] or "Địa điểm"
        if (p["photo_count"] or 0) < 3:
            tips.append({"poi": name, "tip": f"Thêm từ 3 ảnh trở lên cho '{name}' — địa điểm có đủ ảnh được lưu nhiều hơn ~30%."})
        if (p["sunday_open"] or 0) == 0:
            tips.append({"poi": name, "tip": f"Kiểm tra giờ mở cửa Chủ nhật cho '{name}' để không bị ẩn khỏi lịch cuối tuần."})
        if (p["family_amenities"] or 0) == 0:
            tips.append({"poi": name, "tip": f"Đánh dấu tiện ích gia đình (ghế trẻ em / lối xe đẩy) cho '{name}' để tiếp cận nhóm gia đình."})
    if not tips:
        tips.append({"poi": None, "tip": "Hồ sơ địa điểm của bạn đã khá đầy đủ! Hãy tạo thêm ưu đãi voucher để tăng tỷ lệ chuyển đổi."})
    db.commit()
    return {"insights": tips[:6]}


@router.get("/stats/export.csv")
def export_csv(db: Db, user: Account):
    mid = _require_merchant(db, user)
    rows = db.execute(
        text("""
            SELECT p.slug, tv.name, s.date, s.impressions, s.views, s.saves, s.adds, s.bookings, s.revenue
            FROM poi_stats_daily s
            JOIN pois p ON p.id=s.poi_id
            LEFT JOIN poi_translations tv ON tv.poi_id=p.id AND tv.lang='vi'
            WHERE p.merchant_id=:m AND p.deleted_at IS NULL
            ORDER BY s.date DESC, p.slug
        """),
        {"m": mid},
    ).mappings()
    buf = io.StringIO()
    w = csv.writer(buf)
    w.writerow(["slug", "name", "date", "impressions", "views", "saves", "adds", "bookings", "revenue"])
    for r in rows:
        w.writerow([r["slug"], r["name"] or "", r["date"].isoformat(), r["impressions"], r["views"], r["saves"], r["adds"], r["bookings"], r["revenue"]])
    return Response(content=buf.getvalue(), media_type="text/csv", headers={"Content-Disposition": "attachment; filename=merchant_stats.csv"})


# ---- Vouchers (F12) ----------------------------------------------------------
class VoucherIn(BaseModel):
    poi_id: str | None = None
    code: str = Field(min_length=3, max_length=32, pattern=r"^[A-Z0-9_-]+$")
    kind: Literal["percent", "amount", "gift", "combo"] = "percent"
    value: int = Field(ge=0)
    min_spend: int = Field(default=0, ge=0)
    valid_from: datetime | None = None
    valid_to: datetime | None = None
    time_window: dict | None = None  # {"from": "14:00", "to": "17:00"}
    quota: int = Field(default=100, ge=1, le=100000)


class RedeemIn(BaseModel):
    qr_token: str = Field(min_length=4, max_length=200)


@router.get("/vouchers")
def list_vouchers(db: Db, user: Account):
    mid = _require_merchant(db, user)
    rows = db.execute(
        text("""
            SELECT v.id, v.poi_id, v.code, v.kind, v.value, v.min_spend, v.valid_from, v.valid_to, v.time_window, v.quota, v.used, v.status, tv.name AS poi_name
            FROM vouchers v
            LEFT JOIN pois p ON p.id=v.poi_id
            LEFT JOIN poi_translations tv ON tv.poi_id=p.id AND tv.lang='vi'
            WHERE v.merchant_id=:m ORDER BY v.created_at DESC
        """),
        {"m": mid},
    ).mappings()
    db.commit()
    return [
        {**dict(r), "id": str(r["id"]), "poi_id": str(r["poi_id"]) if r["poi_id"] else None, "valid_from": r["valid_from"].isoformat(), "valid_to": r["valid_to"].isoformat()}
        for r in rows
    ]


@router.post("/vouchers", status_code=201)
def create_voucher(body: VoucherIn, db: Db, user: Account):
    mid = _require_merchant(db, user)
    now = datetime.now(timezone.utc)
    vf = body.valid_from or now
    vt = body.valid_to or (now + timedelta(days=30))
    poi_uuid = uuid.UUID(body.poi_id) if body.poi_id else None
    vid = db.execute(
        text("""
            INSERT INTO vouchers(merchant_id, poi_id, code, kind, value, min_spend, valid_from, valid_to, time_window, quota, status)
            VALUES (:m, :p, :c, :k, :val, :ms, :vf, :vt, CAST(:tw AS jsonb), :q, 'active') RETURNING id
        """),
        {"m": mid, "p": poi_uuid, "c": body.code.upper(), "k": body.kind, "val": body.value, "ms": body.min_spend, "vf": vf, "vt": vt, "tw": json.dumps(body.time_window) if body.time_window else None, "q": body.quota},
    ).scalar()
    db.commit()
    return {"id": str(vid), "code": body.code.upper()}


@router.delete("/vouchers/{vid}", status_code=204)
def delete_voucher(vid: str, db: Db, user: Account):
    mid = _require_merchant(db, user)
    db.execute(text("DELETE FROM vouchers WHERE id=:id AND merchant_id=:m"), {"id": uuid.UUID(vid), "m": mid})
    db.commit()


@router.post("/vouchers:redeem")
def redeem_voucher(body: RedeemIn, db: Db, user: Account):
    mid = _require_merchant(db, user)
    row = db.execute(
        text("""
            SELECT c.id, c.status, c.expires_at, v.merchant_id, v.code, v.kind, v.value
            FROM voucher_claims c
            JOIN vouchers v ON v.id=c.voucher_id
            WHERE c.qr_token=:t
        """),
        {"t": body.qr_token.strip()},
    ).mappings().first()
    if row is None or row["merchant_id"] != mid:
        raise AppError("voucher_not_found", "Voucher claim not found", 404)
    if row["status"] != "claimed":
        raise AppError("voucher_used", f"Voucher is already {row['status']}", 409)
    if row["expires_at"] < datetime.now(timezone.utc):
        raise AppError("voucher_expired", "Voucher expired", 410)
    db.execute(text("UPDATE voucher_claims SET status='redeemed' WHERE id=:id"), {"id": row["id"]})
    db.execute(text("INSERT INTO voucher_redemptions(claim_id, merchant_user_id) VALUES (:c, :u)"), {"c": row["id"], "u": user.id})
    db.commit()
    return {"status": "redeemed", "code": row["code"], "kind": row["kind"], "value": row["value"]}


# ---- Ticket Types & Check-in (F14) -------------------------------------------
class TicketTypeIn(BaseModel):
    poi_id: str
    name: str = Field(min_length=2, max_length=120)
    price: int = Field(ge=0)
    child_price: int | None = Field(default=None, ge=0)
    capacity_per_slot: int = Field(default=50, ge=1, le=5000)


@router.get("/ticket-types")
def list_ticket_types(db: Db, user: Account):
    mid = _require_merchant(db, user)
    rows = db.execute(
        text("""
            SELECT tt.id, tt.poi_id, tt.name, tt.price, tt.child_price, tt.capacity_per_slot, tt.is_active, tv.name AS poi_name
            FROM ticket_types tt
            JOIN pois p ON p.id=tt.poi_id
            LEFT JOIN poi_translations tv ON tv.poi_id=p.id AND tv.lang='vi'
            WHERE p.merchant_id=:m AND p.deleted_at IS NULL
            ORDER BY tt.created_at DESC
        """),
        {"m": mid},
    ).mappings()
    db.commit()
    return [{**dict(r), "id": str(r["id"]), "poi_id": str(r["poi_id"])} for r in rows]


@router.post("/ticket-types", status_code=201)
def create_ticket_type(body: TicketTypeIn, db: Db, user: Account):
    mid = _require_merchant(db, user)
    poi_uuid = uuid.UUID(body.poi_id)
    owns = db.execute(text("SELECT 1 FROM pois WHERE id=:p AND merchant_id=:m AND deleted_at IS NULL"), {"p": poi_uuid, "m": mid}).scalar()
    if not owns:
        raise AppError("forbidden", "Place not found for this merchant", 403)
    tid = db.execute(
        text("""
            INSERT INTO ticket_types(poi_id, name, price, child_price, capacity_per_slot)
            VALUES (:p, :n, :pr, :cp, :cap) RETURNING id
        """),
        {"p": poi_uuid, "n": body.name.strip(), "pr": body.price, "cp": body.child_price, "cap": body.capacity_per_slot},
    ).scalar()
    db.execute(text("UPDATE pois SET bookable=true WHERE id=:p"), {"p": poi_uuid})
    db.commit()
    return {"id": str(tid)}


@router.post("/bookings:check-in")
def checkin_booking(body: RedeemIn, db: Db, user: Account):
    mid = _require_merchant(db, user)
    row = db.execute(
        text("""
            SELECT b.id, b.status, b.total, p.merchant_id
            FROM bookings b
            JOIN booking_items bi ON bi.booking_id=b.id
            JOIN ticket_types tt ON tt.id=bi.ticket_type_id
            JOIN pois p ON p.id=tt.poi_id
            WHERE b.qr_token=:t LIMIT 1
        """),
        {"t": body.qr_token.strip()},
    ).mappings().first()
    if row is None or row["merchant_id"] != mid:
        raise AppError("booking_not_found", "Ticket not found", 404)
    if row["status"] != "paid":
        raise AppError("invalid_ticket_status", f"Ticket status is {row['status']}", 409)
    db.execute(text("UPDATE bookings SET status='checked_in', updated_at=now() WHERE id=:id"), {"id": row["id"]})
    db.commit()
    return {"booking_id": str(row["id"]), "status": "checked_in", "total": row["total"]}


# ---- Sponsored Campaigns (F18) -----------------------------------------------
class CampaignIn(BaseModel):
    poi_id: str
    plan: Literal["featured_feed", "boost_planner", "event_highlight"] = "featured_feed"
    budget: int = Field(ge=100000)
    days: int = Field(default=7, ge=1, le=90)


@router.get("/campaigns")
def list_campaigns(db: Db, user: Account):
    mid = _require_merchant(db, user)
    rows = db.execute(
        text("""
            SELECT c.id, c.poi_id, c.plan, c.budget, c.start_at, c.end_at, c.status, tv.name AS poi_name
            FROM campaigns c
            JOIN pois p ON p.id=c.poi_id
            LEFT JOIN poi_translations tv ON tv.poi_id=p.id AND tv.lang='vi'
            WHERE c.merchant_id=:m ORDER BY c.created_at DESC
        """),
        {"m": mid},
    ).mappings()
    db.commit()
    return [{**dict(r), "id": str(r["id"]), "poi_id": str(r["poi_id"]), "start_at": r["start_at"].isoformat(), "end_at": r["end_at"].isoformat()} for r in rows]


@router.post("/campaigns", status_code=201)
def create_campaign(body: CampaignIn, db: Db, user: Account):
    mid = _require_merchant(db, user)
    poi_uuid = uuid.UUID(body.poi_id)
    owns = db.execute(text("SELECT 1 FROM pois WHERE id=:p AND merchant_id=:m AND deleted_at IS NULL"), {"p": poi_uuid, "m": mid}).scalar()
    if not owns:
        raise AppError("forbidden", "Place not found for this merchant", 403)
    now = datetime.now(timezone.utc)
    cid = db.execute(
        text("""
            INSERT INTO campaigns(merchant_id, poi_id, plan, budget, start_at, end_at, status)
            VALUES (:m, :p, :pl, :b, :s, :e, 'pending') RETURNING id
        """),
        {"m": mid, "p": poi_uuid, "pl": body.plan, "b": body.budget, "s": now, "e": now + timedelta(days=body.days)},
    ).scalar()
    db.commit()
    return {"id": str(cid), "status": "pending"}


# ---- Special Events per POI --------------------------------------------------
class MerchantEventIn(BaseModel):
    poi_id: str
    title_vi: str = Field(min_length=2, max_length=200)
    title_en: str = Field(default="", max_length=200)
    description_vi: str = Field(default="", max_length=2000)
    category: str = Field(default="festival", max_length=40)
    start_at: datetime
    end_at: datetime | None = None
    rrule: str | None = Field(default=None, max_length=160)
    time_of_day_start: str | None = Field(default=None, pattern=r"^\d{2}:\d{2}$")
    time_of_day_end: str | None = Field(default=None, pattern=r"^\d{2}:\d{2}$")


@router.get("/events")
def list_merchant_events(db: Db, user: Account):
    mid = _require_merchant(db, user)
    rows = db.execute(
        text("""
            SELECT e.id, e.poi_id, e.title_i18n, e.description_i18n, e.category, e.start_at, e.end_at, e.rrule,
                   to_char(e.time_of_day_start,'HH24:MI') AS time_of_day_start,
                   to_char(e.time_of_day_end,'HH24:MI') AS time_of_day_end,
                   e.status, tv.name AS poi_name
            FROM events e
            JOIN pois p ON p.id=e.poi_id
            LEFT JOIN poi_translations tv ON tv.poi_id=p.id AND tv.lang='vi'
            WHERE p.merchant_id=:m AND p.deleted_at IS NULL
            ORDER BY e.created_at DESC
        """),
        {"m": mid},
    ).mappings()
    db.commit()
    return [
        {
            **dict(r),
            "id": str(r["id"]),
            "poi_id": str(r["poi_id"]),
            "start_at": r["start_at"].isoformat(),
            "end_at": r["end_at"].isoformat() if r["end_at"] else None,
        }
        for r in rows
    ]


@router.post("/events", status_code=201)
def create_merchant_event(body: MerchantEventIn, db: Db, user: Account):
    mid = _require_merchant(db, user)
    poi_uuid = uuid.UUID(body.poi_id)
    poi = db.execute(
        text("SELECT p.destination_id, p.location, m.verification_status FROM pois p JOIN merchants m ON m.id=p.merchant_id WHERE p.id=:p AND p.merchant_id=:m AND p.deleted_at IS NULL"),
        {"p": poi_uuid, "m": mid},
    ).mappings().first()
    if poi is None:
        raise AppError("forbidden", "Place not found for this merchant", 403)
    # Đối tác đã xác thực (verified) được xuất bản ngay; chưa xác thực lưu draft chờ admin duyệt
    status = "published" if poi["verification_status"] == "verified" else "draft"
    title_i18n = json.dumps({"vi": body.title_vi.strip(), "en": (body.title_en or body.title_vi).strip()}, ensure_ascii=False)
    desc_i18n = json.dumps({"vi": body.description_vi.strip(), "en": body.description_vi.strip()}, ensure_ascii=False)
    eid = db.execute(
        text("""
            INSERT INTO events(destination_id, poi_id, slug, title_i18n, description_i18n, category, location, start_at, end_at, rrule, time_of_day_start, time_of_day_end, status, source, created_by)
            VALUES (:d, :p, :s, CAST(:t AS jsonb), CAST(:desc AS jsonb), :c, :loc, :sa, :ea, :rr, CAST(:ts AS time), CAST(:te AS time), :st, 'merchant', :u)
            RETURNING id
        """),
        {
            "d": poi["destination_id"],
            "p": poi_uuid,
            "s": f"ev-{uuid.uuid4().hex[:8]}",
            "t": title_i18n,
            "desc": desc_i18n,
            "c": body.category,
            "loc": poi["location"],
            "sa": body.start_at,
            "ea": body.end_at,
            "rr": body.rrule,
            "ts": body.time_of_day_start,
            "te": body.time_of_day_end,
            "st": status,
            "u": user.id,
        },
    ).scalar()
    db.commit()
    return {"id": str(eid), "status": status}


@router.delete("/events/{eid}", status_code=204)
def delete_merchant_event(eid: str, db: Db, user: Account):
    mid = _require_merchant(db, user)
    db.execute(
        text("DELETE FROM events e USING pois p WHERE e.id=:id AND e.poi_id=p.id AND p.merchant_id=:m"),
        {"id": uuid.UUID(eid), "m": mid},
    )
    db.commit()


# ---- Menu / Prices per POI (F09) ---------------------------------------------
class PriceItemIn(BaseModel):
    kind: Literal["ticket", "avg_meal", "dish", "service"] = "dish"
    name: str = Field(min_length=1, max_length=120)
    amount: int = Field(ge=0)
    child_amount: int | None = Field(default=None, ge=0)
    unit: str | None = Field(default=None, max_length=40)


@router.get("/pois/{poi_id}/prices")
def list_poi_prices(poi_id: str, db: Db, user: Account):
    mid = _require_merchant(db, user)
    p_uuid = uuid.UUID(poi_id)
    owns = db.execute(text("SELECT 1 FROM pois WHERE id=:p AND merchant_id=:m AND deleted_at IS NULL"), {"p": p_uuid, "m": mid}).scalar()
    if not owns:
        raise AppError("forbidden", "Place not found", 403)
    rows = db.execute(
        text("SELECT id, kind, name, amount, child_amount, unit FROM poi_prices WHERE poi_id=:p ORDER BY kind, amount"),
        {"p": p_uuid},
    ).mappings()
    return [{**dict(r), "id": str(r["id"])} for r in rows]


@router.post("/pois/{poi_id}/prices", status_code=201)
def add_poi_price(poi_id: str, body: PriceItemIn, db: Db, user: Account):
    mid = _require_merchant(db, user)
    p_uuid = uuid.UUID(poi_id)
    owns = db.execute(text("SELECT 1 FROM pois WHERE id=:p AND merchant_id=:m AND deleted_at IS NULL"), {"p": p_uuid, "m": mid}).scalar()
    if not owns:
        raise AppError("forbidden", "Place not found", 403)
    pid = db.execute(
        text("INSERT INTO poi_prices(poi_id, kind, name, amount, child_amount, unit, source) VALUES (:p, :k, :n, :a, :ca, :u, 'merchant') RETURNING id"),
        {"p": p_uuid, "k": body.kind, "n": body.name.strip(), "a": body.amount, "ca": body.child_amount, "u": body.unit},
    ).scalar()
    db.commit()
    return {"id": str(pid)}


@router.delete("/pois/{poi_id}/prices/{price_id}", status_code=204)
def delete_poi_price(poi_id: str, price_id: str, db: Db, user: Account):
    mid = _require_merchant(db, user)
    db.execute(
        text("DELETE FROM poi_prices pp USING pois p WHERE pp.id=:pid AND pp.poi_id=p.id AND p.id=:p AND p.merchant_id=:m"),
        {"pid": uuid.UUID(price_id), "p": uuid.UUID(poi_id), "m": mid},
    )
    db.commit()
