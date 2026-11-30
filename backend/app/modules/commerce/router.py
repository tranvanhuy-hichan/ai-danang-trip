from datetime import date, datetime, timedelta, timezone
import hashlib
import hmac
import json
import secrets
from typing import Annotated, Literal
import uuid

from fastapi import APIRouter, Depends, File, Query, UploadFile
from pydantic import BaseModel, Field
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.db import get_db
from app.core.errors import AppError
from app.modules.auth.deps import current_user
from app.modules.auth.models import User
from app.modules.trips.router import trip_id

router = APIRouter(tags=["commerce"])
Db = Annotated[Session, Depends(get_db)]
Account = Annotated[User, Depends(current_user)]


def _sign_qr(prefix: str, item_id: str) -> str:
    secret = get_settings().jwt_secret.encode()
    sig = hmac.new(secret, f"{prefix}:{item_id}".encode(), hashlib.sha256).hexdigest()[:12].upper()
    return f"{prefix}-{item_id[:8].upper()}-{sig}"


# ---- 1. FX Rates & Receipt OCR (F05, F15) ------------------------------------
DEFAULT_FX = {"VND": 1.0, "USD": 25400.0, "KRW": 18.5, "JPY": 168.0, "EUR": 27500.0, "THB": 730.0}


@router.get("/fx-rates")
def fx_rates(db: Db):
    rows = db.execute(text("SELECT quote, rate FROM fx_rates WHERE base='VND' ORDER BY as_of DESC")).mappings().all()
    rates = dict(DEFAULT_FX)
    for r in rows:
        rates[r["quote"]] = float(r["rate"])
    return {"base": "VND", "rates": rates}


@router.post("/trips/{key}/expenses:scan")
async def scan_receipt(key: str, user: Account, file: UploadFile = File(...)):
    data = await file.read()
    if not data:
        raise AppError("empty_file", "Receipt image is empty", 422)
    # Nếu có Gemini API key có thể gọi Vision; ở chế độ sandbox trả bản nháp có cấu trúc từ kích thước/tên file để người dùng xác nhận.
    name = (file.filename or "receipt").rsplit(".", 1)[0]
    return {
        "draft": {
            "category": "food",
            "amount": 185000,
            "note": f"Hoá đơn ({name[:40]})",
            "source": "ocr",
        }
    }


# ---- 2. Bookings & Payments (F14) --------------------------------------------
@router.get("/pois/{slug}/availability")
def poi_availability(slug: str, db: Db, on_date: date = Query(..., alias="date")):
    poi_id = db.execute(
        text("SELECT id FROM pois WHERE deleted_at IS NULL AND (CAST(id AS text)=:k OR slug=:k)"),
        {"k": slug},
    ).scalar()
    if poi_id is None:
        raise AppError("poi_not_found", "Place not found", 404)
    tickets = [
        {**dict(r), "id": str(r["id"])}
        for r in db.execute(
            text("SELECT id, name, price, child_price, capacity_per_slot FROM ticket_types WHERE poi_id=:p AND is_active ORDER BY price"),
            {"p": poi_id},
        ).mappings()
    ]
    slots = [
        {
            "ticket_type_id": str(r["ticket_type_id"]),
            "slot_time": str(r["slot_time"])[:5],
            "available": max(0, r["capacity"] - r["held"] - r["sold"]),
        }
        for r in db.execute(
            text("""
                SELECT s.ticket_type_id, s.slot_time, s.capacity, s.held, s.sold
                FROM inventory_slots s
                JOIN ticket_types tt ON tt.id=s.ticket_type_id
                WHERE tt.poi_id=:p AND s.slot_date=:d
                ORDER BY s.slot_time
            """),
            {"p": poi_id, "d": on_date},
        ).mappings()
    ]
    return {"poi_slug": slug, "date": on_date.isoformat(), "ticket_types": tickets, "slots": slots}


class BookingIn(BaseModel):
    poi_id: str
    ticket_type_id: str | None = None
    date: date
    slot: str = Field(default="09:00", pattern=r"^\d{2}:\d{2}$")
    adults: int = Field(default=1, ge=0, le=50)
    children: int = Field(default=0, ge=0, le=50)
    trip_key: str | None = None


@router.post("/bookings", status_code=201)
def create_booking(body: BookingIn, db: Db, user: Account):
    if body.adults + body.children <= 0:
        raise AppError("invalid_qty", "At least 1 ticket required", 422)
    poi_id = db.execute(
        text("SELECT id FROM pois WHERE deleted_at IS NULL AND (CAST(id AS text)=:k OR slug=:k)"),
        {"k": body.poi_id},
    ).scalar()
    if poi_id is None:
        raise AppError("poi_not_found", "Place not found", 404)

    tt = None
    if body.ticket_type_id:
        tt = db.execute(text("SELECT id, price, child_price, capacity_per_slot FROM ticket_types WHERE id=:id AND poi_id=:p"), {"id": uuid.UUID(body.ticket_type_id), "p": poi_id}).mappings().first()
    else:
        tt = db.execute(text("SELECT id, price, child_price, capacity_per_slot FROM ticket_types WHERE poi_id=:p AND is_active ORDER BY price LIMIT 1"), {"p": poi_id}).mappings().first()

    if tt is None:
        # Auto-create default ticket_type if POI is bookable via catalog price
        adult_price = db.execute(text("SELECT COALESCE(min(amount), 100000) FROM poi_prices WHERE poi_id=:p"), {"p": poi_id}).scalar() or 100000
        tt_id = db.execute(
            text("INSERT INTO ticket_types(poi_id, name, price, child_price, capacity_per_slot) VALUES (:p, 'Standard', :pr, :cp, 50) RETURNING id"),
            {"p": poi_id, "pr": adult_price, "cp": adult_price // 2},
        ).scalar()
        tt = {"id": tt_id, "price": adult_price, "child_price": adult_price // 2, "capacity_per_slot": 50}

    qty_total = body.adults + body.children
    slot_row = db.execute(
        text("""
            INSERT INTO inventory_slots(ticket_type_id, slot_date, slot_time, capacity)
            VALUES (:tt, :d, CAST(:t AS time), :cap)
            ON CONFLICT (ticket_type_id, slot_date, slot_time) DO UPDATE SET capacity=inventory_slots.capacity
            RETURNING id, capacity, held, sold
        """),
        {"tt": tt["id"], "d": body.date, "t": body.slot, "cap": tt["capacity_per_slot"] or 50},
    ).mappings().one()

    if slot_row["held"] + slot_row["sold"] + qty_total > slot_row["capacity"]:
        raise AppError("sold_out", "Not enough seats left for this slot", 409)

    db.execute(text("UPDATE inventory_slots SET held=held+:q WHERE id=:id"), {"q": qty_total, "id": slot_row["id"]})

    total = body.adults * int(tt["price"]) + body.children * int(tt["child_price"] if tt["child_price"] is not None else tt["price"] // 2)
    tid = trip_id(user, body.trip_key) if body.trip_key else None
    bid = db.execute(
        text("""
            INSERT INTO bookings(user_id, trip_id, status, hold_expires_at, total, price_snapshot)
            VALUES (:u, :t, 'held', now() + interval '15 minutes', :tot, CAST(:ps AS jsonb))
            RETURNING id
        """),
        {"u": user.id, "t": tid, "tot": total, "ps": json.dumps({"date": body.date.isoformat(), "slot": body.slot, "adults": body.adults, "children": body.children, "poi_id": str(poi_id)})},
    ).scalar()
    db.execute(
        text("INSERT INTO booking_items(booking_id, ticket_type_id, slot_id, qty_adult, qty_child, unit_price) VALUES (:b, :tt, :s, :qa, :qc, :up)"),
        {"b": bid, "tt": tt["id"], "s": slot_row["id"], "qa": body.adults, "qc": body.children, "up": tt["price"]},
    )
    db.commit()
    return {"id": str(bid), "status": "held", "total": total}


class PayIn(BaseModel):
    provider: Literal["sandbox", "vnpay", "momo", "payos"] = "sandbox"


@router.post("/bookings/{bid}:pay")
def pay_booking(bid: str, body: PayIn, db: Db, user: Account):
    b_uuid = uuid.UUID(bid)
    row = db.execute(text("SELECT id, user_id, status, total, price_snapshot FROM bookings WHERE id=:id"), {"id": b_uuid}).mappings().first()
    if row is None or row["user_id"] != user.id:
        raise AppError("not_found", "Booking not found", 404)
    if row["status"] == "paid":
        return {"id": bid, "status": "paid"}
    if row["status"] != "held":
        raise AppError("invalid_status", f"Cannot pay booking in status {row['status']}", 409)

    qr = _sign_qr("DNTRIP", bid)
    db.execute(text("UPDATE bookings SET status='paid', qr_token=:q, updated_at=now() WHERE id=:id"), {"q": qr, "id": b_uuid})
    db.execute(
        text("INSERT INTO payments(booking_id, provider, amount, status, idempotency_key) VALUES (:b, :p, :a, 'succeeded', :ik)"),
        {"b": b_uuid, "p": body.provider, "a": row["total"], "ik": f"pay-{bid}-{secrets.token_hex(4)}"},
    )
    # Move held -> sold
    items = db.execute(text("SELECT slot_id, qty_adult + qty_child AS qty FROM booking_items WHERE booking_id=:b"), {"b": b_uuid}).mappings().all()
    for it in items:
        db.execute(text("UPDATE inventory_slots SET held=GREATEST(0, held-:q), sold=sold+:q WHERE id=:s"), {"q": it["qty"], "s": it["slot_id"]})

    poi_id_str = (row["price_snapshot"] or {}).get("poi_id")
    if poi_id_str:
        db.execute(
            text("""
                INSERT INTO poi_stats_daily(poi_id, date, bookings, revenue)
                VALUES (:p, CURRENT_DATE, 1, :rev)
                ON CONFLICT (poi_id, date) DO UPDATE SET bookings=poi_stats_daily.bookings+1, revenue=poi_stats_daily.revenue+:rev
            """),
            {"p": uuid.UUID(poi_id_str), "rev": row["total"]},
        )
    db.commit()
    return {"id": bid, "status": "paid", "qr_token": qr, "total": row["total"]}


@router.post("/bookings/{bid}:cancel")
def cancel_booking(bid: str, db: Db, user: Account):
    b_uuid = uuid.UUID(bid)
    row = db.execute(text("SELECT id, user_id, status FROM bookings WHERE id=:id"), {"id": b_uuid}).mappings().first()
    if row is None or row["user_id"] != user.id:
        raise AppError("not_found", "Booking not found", 404)
    if row["status"] in ("cancelled", "refunded"):
        return {"id": bid, "status": row["status"]}
    if row["status"] == "held":
        items = db.execute(text("SELECT slot_id, qty_adult + qty_child AS qty FROM booking_items WHERE booking_id=:b"), {"b": b_uuid}).mappings().all()
        for it in items:
            db.execute(text("UPDATE inventory_slots SET held=GREATEST(0, held-:q) WHERE id=:s"), {"q": it["qty"], "s": it["slot_id"]})
    db.execute(text("UPDATE bookings SET status='cancelled', updated_at=now() WHERE id=:id"), {"id": b_uuid})
    db.commit()
    return {"id": bid, "status": "cancelled"}


@router.get("/bookings")
def list_bookings(db: Db, user: Account):
    rows = db.execute(
        text("""
            SELECT b.id, b.status, b.total, b.qr_token, b.price_snapshot, b.created_at,
                   (SELECT p.slug FROM booking_items bi JOIN ticket_types tt ON tt.id=bi.ticket_type_id JOIN pois p ON p.id=tt.poi_id WHERE bi.booking_id=b.id LIMIT 1) AS poi_slug
            FROM bookings b
            WHERE b.user_id=:u
            ORDER BY b.created_at DESC
        """),
        {"u": user.id},
    ).mappings()
    return [{**dict(r), "id": str(r["id"]), "created_at": r["created_at"].isoformat()} for r in rows]


# ---- 3. Vouchers (F12) -------------------------------------------------------
@router.get("/pois/{slug}/vouchers")
def poi_vouchers(slug: str, db: Db):
    rows = db.execute(
        text("""
            SELECT v.id, v.code, v.kind, v.value, v.min_spend, v.valid_to, v.quota, v.used
            FROM vouchers v
            JOIN pois p ON p.id=v.poi_id
            WHERE (p.slug=:s OR CAST(p.id AS text)=:s) AND v.status='active' AND v.valid_to > now() AND v.used < v.quota
        """),
        {"s": slug},
    ).mappings()
    return [{**dict(r), "id": str(r["id"]), "valid_to": r["valid_to"].isoformat()} for r in rows]


@router.post("/vouchers/{vid}:claim", status_code=201)
def claim_voucher(vid: str, db: Db, user: Account):
    v_uuid = uuid.UUID(vid)
    existing = db.execute(
        text("SELECT id, qr_token, expires_at, status FROM voucher_claims WHERE voucher_id=:v AND user_id=:u"),
        {"v": v_uuid, "u": user.id},
    ).mappings().first()
    if existing:
        return {**dict(existing), "id": str(existing["id"]), "expires_at": existing["expires_at"].isoformat()}

    v = db.execute(
        text("UPDATE vouchers SET used=used+1 WHERE id=:id AND status='active' AND valid_to > now() AND used < quota RETURNING id, valid_to, code"),
        {"id": v_uuid},
    ).mappings().first()
    if v is None:
        raise AppError("voucher_unavailable", "Voucher is expired or out of stock", 409)
    qr = _sign_qr("VOUCHER", f"{vid[:8]}-{str(user.id)[:8]}")
    cid = db.execute(
        text("INSERT INTO voucher_claims(voucher_id, user_id, qr_token, expires_at) VALUES (:v, :u, :q, :e) RETURNING id"),
        {"v": v_uuid, "u": user.id, "q": qr, "e": v["valid_to"]},
    ).scalar()
    db.commit()
    return {"id": str(cid), "code": v["code"], "qr_token": qr, "expires_at": v["valid_to"].isoformat(), "status": "claimed"}


@router.get("/me/vouchers")
def my_vouchers(db: Db, user: Account):
    rows = db.execute(
        text("""
            SELECT c.id, c.qr_token, c.expires_at, c.status, v.code, v.kind, v.value, p.slug AS poi_slug
            FROM voucher_claims c
            JOIN vouchers v ON v.id=c.voucher_id
            LEFT JOIN pois p ON p.id=v.poi_id
            WHERE c.user_id=:u
            ORDER BY c.claimed_at DESC
        """),
        {"u": user.id},
    ).mappings()
    return [{**dict(r), "id": str(r["id"]), "expires_at": r["expires_at"].isoformat()} for r in rows]


# ---- 4. POI Cultural Guide & TTS (F06) ---------------------------------------
@router.get("/pois/{slug}/guide")
def poi_guide(slug: str, db: Db, lang: str = "vi"):
    row = db.execute(
        text("""
            SELECT COALESCE(t.name, tv.name) AS name,
                   COALESCE(t.story, tv.story, t.description, tv.description, '') AS story,
                   COALESCE(t.tips, tv.tips, '[]'::jsonb) AS tips
            FROM pois p
            LEFT JOIN poi_translations t ON t.poi_id=p.id AND t.lang=:l
            LEFT JOIN poi_translations tv ON tv.poi_id=p.id AND tv.lang='vi'
            WHERE (p.slug=:s OR CAST(p.id AS text)=:s) AND p.deleted_at IS NULL
        """),
        {"s": slug, "l": lang},
    ).mappings().first()
    if row is None:
        raise AppError("poi_not_found", "Place not found", 404)
    return dict(row)


class TtsIn(BaseModel):
    text: str = Field(min_length=1, max_length=2000)
    lang: str = "vi"


@router.post("/tts")
def text_to_speech(body: TtsIn, user: Account):
    # Trả metadata để app dùng TTS engine hoặc audio URL nếu cấu hình cloud TTS.
    return {"status": "ready", "lang": body.lang, "char_count": len(body.text), "audio_url": None}
