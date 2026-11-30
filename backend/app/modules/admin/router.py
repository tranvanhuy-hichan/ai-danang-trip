from datetime import datetime
import json
from typing import Annotated, Literal
import uuid

from fastapi import APIRouter, Depends, Query
from pydantic import BaseModel, Field
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.core.db import get_db
from app.core.errors import AppError
from app.modules.auth.deps import current_user
from app.modules.auth.models import User

router = APIRouter(prefix="/admin", tags=["admin"])
Db = Annotated[Session, Depends(get_db)]
Account = Annotated[User, Depends(current_user)]


def _require_admin(user: User, *, write: bool = False, super_only: bool = False) -> None:
    if user.role != "admin":
        raise AppError("forbidden", "Admin access required", 403)
    if write and user.admin_role == "analyst":
        raise AppError("forbidden", "Analyst role is read-only", 403)
    if super_only and user.admin_role not in ("super_admin", None):
        raise AppError("forbidden", "Super admin access required", 403)


def _audit_admin(db: Session, actor: User, entity: str, entity_id: str | uuid.UUID | None, action: str, before: dict | None = None, after: dict | None = None) -> None:
    eid = uuid.UUID(str(entity_id)) if entity_id else None
    db.execute(
        text("INSERT INTO admin_audit_log(actor_id, entity, entity_id, action, before, after) VALUES (:a, :e, :eid, :act, CAST(:b AS jsonb), CAST(:af AS jsonb))"),
        {"a": actor.id, "e": entity, "eid": eid, "act": action, "b": json.dumps(before) if before else None, "af": json.dumps(after) if after else None},
    )


def _notify_user(db: Session, user_id, kind: str, title: str, body: str) -> None:
    if user_id is None:
        return
    db.execute(
        text("INSERT INTO notifications(user_id, kind, payload) VALUES (:u, :k, CAST(:p AS jsonb))"),
        {"u": user_id, "k": kind, "p": json.dumps({"title": title, "body": body}, ensure_ascii=False)},
    )


# ---- Stats -------------------------------------------------------------------
@router.get("/stats")
def get_stats(db: Db, user: Account):
    _require_admin(user)
    row = db.execute(text("""
        SELECT
          (SELECT count(*) FROM users WHERE deleted_at IS NULL) AS users_total,
          (SELECT count(*) FROM users WHERE deleted_at IS NULL AND role='merchant') AS merchants_total,
          (SELECT count(*) FROM trips WHERE deleted_at IS NULL) AS trips_total,
          (SELECT count(*) FROM pois WHERE deleted_at IS NULL AND status='approved') AS pois_approved,
          (SELECT count(*) FROM pois WHERE deleted_at IS NULL AND status='pending_review') AS pois_pending,
          (SELECT count(*) FROM merchant_verifications WHERE status='pending') AS verifications_pending,
          (SELECT count(*) FROM poi_reports WHERE status='open') AS reports_open,
          (SELECT count(*) FROM campaigns WHERE status='pending') AS campaigns_pending
    """)).mappings().one()
    return dict(row)


# ---- POIs moderation ---------------------------------------------------------
class ReasonIn(BaseModel):
    reason: str | None = Field(default=None, max_length=1000)


@router.get("/pois")
def list_pois(db: Db, user: Account, status: str | None = None):
    _require_admin(user)
    where = "WHERE p.deleted_at IS NULL"
    params: dict = {}
    if status:
        where += " AND p.status=:st"
        params["st"] = status
    rows = db.execute(
        text(f"""
            SELECT p.id, p.slug, p.type, p.address, p.status, p.price_level, p.source, p.created_at,
                   ST_Y(p.location::geometry) AS lat, ST_X(p.location::geometry) AS lng,
                   tv.name, tv.description, m.business_name AS merchant_name,
                   (SELECT to_char(open_time,'HH24:MI') FROM poi_hours WHERE poi_id=p.id AND NOT is_closed ORDER BY weekday LIMIT 1) AS open,
                   (SELECT to_char(close_time,'HH24:MI') FROM poi_hours WHERE poi_id=p.id AND NOT is_closed ORDER BY weekday LIMIT 1) AS close,
                   COALESCE((SELECT array_agg(amenity_code ORDER BY amenity_code) FROM poi_amenities WHERE poi_id=p.id), '{{}}') AS amenities,
                   COALESCE((SELECT jsonb_agg(storage_key ORDER BY sort) FROM poi_media WHERE poi_id=p.id AND kind='image'), '[]'::jsonb) AS photos
            FROM pois p
            LEFT JOIN poi_translations tv ON tv.poi_id=p.id AND tv.lang='vi'
            LEFT JOIN merchants m ON m.id=p.merchant_id
            {where}
            ORDER BY (p.status='pending_review') DESC, p.created_at DESC
            LIMIT 200
        """),
        params,
    ).mappings()
    return [
        {**dict(r), "id": str(r["id"]), "created_at": r["created_at"].isoformat()}
        for r in rows
    ]


def _set_poi_status(db: Session, user: User, key: str, new_status: str, reason: str | None = None) -> dict:
    row = db.execute(
        text("""
            SELECT p.id, p.status, m.owner_user_id, tv.name
            FROM pois p
            LEFT JOIN merchants m ON m.id=p.merchant_id
            LEFT JOIN poi_translations tv ON tv.poi_id=p.id AND tv.lang='vi'
            WHERE p.deleted_at IS NULL AND (CAST(p.id AS text)=:k OR p.slug=:k)
        """),
        {"k": key},
    ).mappings().first()
    if row is None:
        raise AppError("poi_not_found", "Place not found", 404)
    db.execute(text("UPDATE pois SET status=:s, updated_at=now() WHERE id=:id"), {"s": new_status, "id": row["id"]})
    db.execute(
        text("INSERT INTO poi_audit_log(poi_id, actor_id, action, diff) VALUES (:p, :a, :act, CAST(:d AS jsonb))"),
        {"p": row["id"], "a": user.id, "act": new_status, "d": json.dumps({"reason": reason})},
    )
    _audit_admin(db, user, "poi", row["id"], new_status, {"status": row["status"]}, {"status": new_status, "reason": reason})
    _notify_user(
        db,
        row["owner_user_id"],
        "poi_review",
        f"Địa điểm '{row['name'] or key}': {new_status}",
        reason or ("Địa điểm đã được duyệt và hiển thị với du khách." if new_status == "approved" else "Trạng thái địa điểm đã được cập nhật."),
    )
    db.commit()
    return {"id": str(row["id"]), "status": new_status}


@router.post("/pois/{key}:approve")
def approve_poi(key: str, db: Db, user: Account):
    _require_admin(user, write=True)
    return _set_poi_status(db, user, key, "approved")


@router.post("/pois/{key}:reject")
def reject_poi(key: str, body: ReasonIn, db: Db, user: Account):
    _require_admin(user, write=True)
    if not body.reason or not body.reason.strip():
        raise AppError("reason_required", "Rejection reason is required", 422)
    return _set_poi_status(db, user, key, "rejected", body.reason.strip())


@router.post("/pois/{key}:suspend")
def suspend_poi(key: str, body: ReasonIn, db: Db, user: Account):
    _require_admin(user, write=True)
    return _set_poi_status(db, user, key, "suspended", body.reason)


# ---- Merchant verifications --------------------------------------------------
@router.get("/verifications")
def list_verifications(db: Db, user: Account, status: str | None = None):
    _require_admin(user)
    where = "WHERE true"
    params: dict = {}
    if status:
        where += " AND v.status=:st"
        params["st"] = status
    rows = db.execute(
        text(f"""
            SELECT v.id, v.merchant_id, v.status, v.reason, v.created_at, v.reviewed_at,
                   m.business_name, m.tax_code, m.phone, m.email,
                   COALESCE((
                     SELECT jsonb_agg(jsonb_build_object('kind', d.kind, 'url', d.storage_key))
                     FROM verification_documents d WHERE d.verification_id=v.id
                   ), '[]'::jsonb) AS documents
            FROM merchant_verifications v
            JOIN merchants m ON m.id=v.merchant_id
            {where}
            ORDER BY (v.status='pending') DESC, v.created_at DESC
        """),
        params,
    ).mappings()
    return [
        {
            **dict(r),
            "id": str(r["id"]),
            "merchant_id": str(r["merchant_id"]),
            "created_at": r["created_at"].isoformat(),
            "reviewed_at": r["reviewed_at"].isoformat() if r["reviewed_at"] else None,
        }
        for r in rows
    ]


def _review_verification(db: Session, user: User, vid: str, approve: bool, reason: str | None = None) -> dict:
    try:
        v_uuid = uuid.UUID(vid)
    except ValueError as e:
        raise AppError("not_found", "Verification not found", 404) from e
    row = db.execute(
        text("""
            SELECT v.id, v.merchant_id, v.status, m.owner_user_id, m.business_name
            FROM merchant_verifications v JOIN merchants m ON m.id=v.merchant_id
            WHERE v.id=:id
        """),
        {"id": v_uuid},
    ).mappings().first()
    if row is None:
        raise AppError("not_found", "Verification not found", 404)
    v_status = "approved" if approve else "rejected"
    m_status = "verified" if approve else "rejected"
    db.execute(
        text("UPDATE merchant_verifications SET status=:s, reviewer_id=:r, reason=:rs, reviewed_at=now() WHERE id=:id"),
        {"s": v_status, "r": user.id, "rs": reason, "id": v_uuid},
    )
    db.execute(text("UPDATE merchants SET verification_status=:ms, updated_at=now() WHERE id=:m"), {"ms": m_status, "m": row["merchant_id"]})
    _audit_admin(db, user, "merchant_verification", v_uuid, v_status, {"status": row["status"]}, {"status": v_status, "reason": reason})
    _notify_user(
        db,
        row["owner_user_id"],
        "verification",
        f"Xác thực đối tác '{row['business_name']}': {m_status}",
        reason or ("Chúc mừng! Bạn đã được cấp huy hiệu Địa phương uy tín." if approve else "Hồ sơ cần bổ sung thông tin."),
    )
    db.commit()
    return {"id": str(v_uuid), "status": v_status}


@router.post("/verifications/{vid}:approve")
def approve_verification(vid: str, db: Db, user: Account):
    _require_admin(user, write=True)
    return _review_verification(db, user, vid, True)


@router.post("/verifications/{vid}:reject")
def reject_verification(vid: str, body: ReasonIn, db: Db, user: Account):
    _require_admin(user, write=True)
    if not body.reason or not body.reason.strip():
        raise AppError("reason_required", "Rejection reason is required", 422)
    return _review_verification(db, user, vid, False, body.reason.strip())


# ---- POI Reports -------------------------------------------------------------
class ResolveReportIn(BaseModel):
    action: Literal["accepted", "dismissed"]
    suspend_poi: bool = False


@router.get("/reports")
def list_reports(db: Db, user: Account, status: str | None = None):
    _require_admin(user)
    where = "WHERE true"
    params: dict = {}
    if status:
        where += " AND r.status=:st"
        params["st"] = status
    rows = db.execute(
        text(f"""
            SELECT r.id, r.poi_id, r.reason, r.status, r.created_at,
                   p.slug AS poi_slug, tv.name AS poi_name, u.email AS reporter_email
            FROM poi_reports r
            JOIN pois p ON p.id=r.poi_id
            LEFT JOIN poi_translations tv ON tv.poi_id=p.id AND tv.lang='vi'
            LEFT JOIN users u ON u.id=r.user_id
            {where}
            ORDER BY (r.status='open') DESC, r.created_at DESC
        """),
        params,
    ).mappings()
    return [{**dict(r), "id": str(r["id"]), "poi_id": str(r["poi_id"]), "created_at": r["created_at"].isoformat()} for r in rows]


@router.post("/reports/{rid}:resolve")
def resolve_report(rid: str, body: ResolveReportIn, db: Db, user: Account):
    _require_admin(user, write=True)
    try:
        r_uuid = uuid.UUID(rid)
    except ValueError as e:
        raise AppError("not_found", "Report not found", 404) from e
    row = db.execute(text("SELECT id, poi_id, status FROM poi_reports WHERE id=:id"), {"id": r_uuid}).mappings().first()
    if row is None:
        raise AppError("not_found", "Report not found", 404)
    db.execute(text("UPDATE poi_reports SET status=:s, handled_by=:h WHERE id=:id"), {"s": body.action, "h": user.id, "id": r_uuid})
    if body.action == "accepted" and body.suspend_poi:
        db.execute(text("UPDATE pois SET status='suspended', updated_at=now() WHERE id=:p"), {"p": row["poi_id"]})
    _audit_admin(db, user, "poi_report", r_uuid, body.action, {"status": row["status"]}, {"status": body.action, "suspend_poi": body.suspend_poi})
    db.commit()
    return {"id": str(r_uuid), "status": body.action}


# ---- Users management --------------------------------------------------------
class UpdateUserIn(BaseModel):
    status: Literal["active", "locked"] | None = None
    role: Literal["tourist", "merchant", "admin"] | None = None
    admin_role: Literal["super_admin", "moderator", "content_editor", "analyst"] | None = None


@router.get("/users")
def list_users(db: Db, user: Account, role: str | None = None, q: str | None = None):
    _require_admin(user)
    where = "WHERE deleted_at IS NULL"
    params: dict = {}
    if role:
        where += " AND role=:r"
        params["r"] = role
    if q and q.strip():
        where += " AND (lower(email) LIKE :q OR lower(coalesce(display_name,'')) LIKE :q)"
        params["q"] = f"%{q.strip().lower()}%"
    rows = db.execute(
        text(f"SELECT id, email, display_name, role, admin_role, status, is_guest, created_at FROM users {where} ORDER BY created_at DESC LIMIT 200"),
        params,
    ).mappings()
    return [{**dict(r), "id": str(r["id"]), "created_at": r["created_at"].isoformat()} for r in rows]


@router.patch("/users/{uid}")
def update_user(uid: str, body: UpdateUserIn, db: Db, user: Account):
    _require_admin(user, write=True)
    if body.role is not None or body.admin_role is not None:
        _require_admin(user, super_only=True)
    try:
        u_uuid = uuid.UUID(uid)
    except ValueError as e:
        raise AppError("not_found", "User not found", 404) from e
    row = db.execute(text("SELECT id, status, role, admin_role FROM users WHERE id=:id AND deleted_at IS NULL"), {"id": u_uuid}).mappings().first()
    if row is None:
        raise AppError("not_found", "User not found", 404)
    new_status = body.status or row["status"]
    new_role = body.role or row["role"]
    new_admin_role = body.admin_role if new_role == "admin" else None
    if new_role == "admin" and new_admin_role is None:
        new_admin_role = row["admin_role"] or "moderator"
    db.execute(
        text("UPDATE users SET status=:s, role=:r, admin_role=:ar, updated_at=now() WHERE id=:id"),
        {"s": new_status, "r": new_role, "ar": new_admin_role, "id": u_uuid},
    )
    _audit_admin(db, user, "user", u_uuid, "updated", dict(row), {"status": new_status, "role": new_role, "admin_role": new_admin_role})
    db.commit()
    return {"id": str(u_uuid), "status": new_status, "role": new_role, "admin_role": new_admin_role}


# ---- Events, Tags, Knowledge -------------------------------------------------
class EventIn(BaseModel):
    poi_id: str | None = None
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
def list_events(db: Db, user: Account):
    _require_admin(user)
    rows = db.execute(
        text("""
            SELECT e.id, e.poi_id, e.title_i18n, e.description_i18n, e.category, e.start_at, e.end_at, e.rrule,
                   to_char(e.time_of_day_start,'HH24:MI') AS time_of_day_start,
                   to_char(e.time_of_day_end,'HH24:MI') AS time_of_day_end,
                   e.status, tv.name AS poi_name
            FROM events e
            LEFT JOIN pois p ON p.id=e.poi_id
            LEFT JOIN poi_translations tv ON tv.poi_id=p.id AND tv.lang='vi'
            ORDER BY (e.status='draft') DESC, e.start_at DESC LIMIT 100
        """)
    ).mappings()
    return [
        {
            "id": str(r["id"]),
            "poi_id": str(r["poi_id"]) if r["poi_id"] else None,
            "poi_name": r["poi_name"],
            "title_i18n": r["title_i18n"],
            "description_i18n": r["description_i18n"],
            "category": r["category"],
            "start_at": r["start_at"].isoformat(),
            "end_at": r["end_at"].isoformat() if r["end_at"] else None,
            "rrule": r["rrule"],
            "time_of_day_start": r["time_of_day_start"],
            "time_of_day_end": r["time_of_day_end"],
            "status": r["status"],
        }
        for r in rows
    ]


@router.post("/events", status_code=201)
def create_event(body: EventIn, db: Db, user: Account):
    _require_admin(user, write=True)
    dest = db.execute(text("SELECT id FROM destinations WHERE code='danang'")).scalar()
    poi_uuid = uuid.UUID(body.poi_id) if body.poi_id else None
    loc = db.execute(text("SELECT location FROM pois WHERE id=:p"), {"p": poi_uuid}).scalar() if poi_uuid else None
    title_i18n = json.dumps({"vi": body.title_vi.strip(), "en": (body.title_en or body.title_vi).strip()}, ensure_ascii=False)
    desc_i18n = json.dumps({"vi": body.description_vi.strip(), "en": body.description_vi.strip()}, ensure_ascii=False)
    eid = db.execute(
        text("""
            INSERT INTO events(destination_id, poi_id, slug, title_i18n, description_i18n, category, location, start_at, end_at, rrule, time_of_day_start, time_of_day_end, status, source, created_by)
            VALUES (:d, :p, :s, CAST(:t AS jsonb), CAST(:desc AS jsonb), :c, :loc, :sa, :ea, :rr, CAST(:ts AS time), CAST(:te AS time), 'published', 'admin', :u)
            RETURNING id
        """),
        {
            "d": dest,
            "p": poi_uuid,
            "s": f"ev-{uuid.uuid4().hex[:8]}",
            "t": title_i18n,
            "desc": desc_i18n,
            "c": body.category,
            "loc": loc,
            "sa": body.start_at,
            "ea": body.end_at,
            "rr": body.rrule,
            "ts": body.time_of_day_start,
            "te": body.time_of_day_end,
            "u": user.id,
        },
    ).scalar()
    _audit_admin(db, user, "event", eid, "created", None, {"title": body.title_vi})
    db.commit()
    return {"id": str(eid)}


@router.post("/events/{eid}:publish")
def publish_event(eid: str, db: Db, user: Account):
    _require_admin(user, write=True)
    db.execute(text("UPDATE events SET status='published', updated_at=now() WHERE id=:id"), {"id": uuid.UUID(eid)})
    _audit_admin(db, user, "event", eid, "published")
    db.commit()
    return {"id": eid, "status": "published"}


@router.delete("/events/{eid}", status_code=204)
def delete_event(eid: str, db: Db, user: Account):
    _require_admin(user, write=True)
    db.execute(text("DELETE FROM events WHERE id=:id"), {"id": uuid.UUID(eid)})
    _audit_admin(db, user, "event", eid, "deleted")
    db.commit()


class TagIn(BaseModel):
    code: str = Field(min_length=2, max_length=40, pattern=r"^[a-z0-9_]+$")
    kind: Literal["interest", "cuisine", "culture", "vibe", "audience"] = "interest"
    name_vi: str = Field(min_length=1, max_length=80)
    name_en: str = Field(min_length=1, max_length=80)


@router.get("/tags")
def list_tags(db: Db, user: Account):
    _require_admin(user)
    rows = db.execute(text("SELECT id, code, kind, name_i18n FROM tags ORDER BY kind, code")).mappings()
    return [{**dict(r), "id": str(r["id"])} for r in rows]


@router.post("/tags", status_code=201)
def create_tag(body: TagIn, db: Db, user: Account):
    _require_admin(user, write=True)
    tid = db.execute(
        text("INSERT INTO tags(code, kind, name_i18n) VALUES (:c, :k, CAST(:n AS jsonb)) ON CONFLICT (code) DO UPDATE SET kind=EXCLUDED.kind, name_i18n=EXCLUDED.name_i18n RETURNING id"),
        {"c": body.code, "k": body.kind, "n": json.dumps({"vi": body.name_vi, "en": body.name_en}, ensure_ascii=False)},
    ).scalar()
    _audit_admin(db, user, "tag", tid, "upserted", None, {"code": body.code})
    db.commit()
    return {"id": str(tid), "code": body.code}


@router.delete("/tags/{tid}", status_code=204)
def delete_tag(tid: str, db: Db, user: Account):
    _require_admin(user, write=True)
    db.execute(text("DELETE FROM tags WHERE id=:id"), {"id": uuid.UUID(tid)})
    db.commit()


class KnowledgeIn(BaseModel):
    kind: Literal["history", "culture", "food", "festival", "etiquette", "practical"] = "culture"
    title: str = Field(min_length=3, max_length=200)
    lang: str = Field(default="vi", max_length=10)
    content: str = Field(min_length=10, max_length=20000)


@router.get("/knowledge")
def list_knowledge(db: Db, user: Account):
    _require_admin(user)
    rows = db.execute(
        text("""
            SELECT d.id, d.kind, d.title, d.lang, d.status, d.created_at,
                   (SELECT count(*) FROM knowledge_chunks c WHERE c.doc_id=d.id) AS chunk_count
            FROM knowledge_docs d ORDER BY d.created_at DESC LIMIT 100
        """)
    ).mappings()
    return [{**dict(r), "id": str(r["id"]), "created_at": r["created_at"].isoformat()} for r in rows]


@router.post("/knowledge", status_code=201)
def create_knowledge(body: KnowledgeIn, db: Db, user: Account):
    _require_admin(user, write=True)
    dest = db.execute(text("SELECT id FROM destinations WHERE code='danang'")).scalar()
    doc_id = db.execute(
        text("""
            INSERT INTO knowledge_docs(destination_id, kind, slug, title, lang, status, reviewed_by)
            VALUES (:d, :k, :s, :t, :l, 'published', :u) RETURNING id
        """),
        {"d": dest, "k": body.kind, "s": f"kb-{uuid.uuid4().hex[:8]}", "t": body.title.strip(), "l": body.lang, "u": user.id},
    ).scalar()
    # Chia đoạn đơn giản theo đoạn văn để RAG có thể tìm kiếm ngay
    paragraphs = [p.strip() for p in body.content.split("\n\n") if p.strip()] or [body.content.strip()]
    for idx, chunk in enumerate(paragraphs):
        db.execute(
            text("INSERT INTO knowledge_chunks(doc_id, seq, lang, content) VALUES (:d, :s, :l, :c)"),
            {"d": doc_id, "s": idx, "l": body.lang, "c": chunk},
        )
    _audit_admin(db, user, "knowledge", doc_id, "created", None, {"title": body.title})
    db.commit()
    return {"id": str(doc_id), "chunks": len(paragraphs)}


@router.delete("/knowledge/{doc_id}", status_code=204)
def delete_knowledge(doc_id: str, db: Db, user: Account):
    _require_admin(user, write=True)
    db.execute(text("DELETE FROM knowledge_docs WHERE id=:id"), {"id": uuid.UUID(doc_id)})
    db.commit()


# ---- Editorial Articles (F08 / F13) ------------------------------------------
class ArticleIn(BaseModel):
    kind: Literal["culture", "food", "festival", "guide"] = "guide"
    title_vi: str = Field(min_length=3, max_length=200)
    title_en: str = Field(default="", max_length=200)
    body_vi: str = Field(min_length=10, max_length=20000)
    body_en: str = Field(default="", max_length=20000)
    cover_url: str | None = Field(default=None, max_length=500)


@router.get("/articles")
def list_admin_articles(db: Db, user: Account):
    _require_admin(user)
    rows = db.execute(
        text("""
            SELECT a.id, a.kind, a.slug, a.status, a.created_at, tv.title, tv.cover_key
            FROM articles a
            LEFT JOIN article_translations tv ON tv.article_id=a.id AND tv.lang='vi'
            ORDER BY a.created_at DESC LIMIT 100
        """)
    ).mappings()
    return [{**dict(r), "id": str(r["id"]), "created_at": r["created_at"].isoformat()} for r in rows]


@router.post("/articles", status_code=201)
def create_article(body: ArticleIn, db: Db, user: Account):
    _require_admin(user, write=True)
    aid = db.execute(
        text("INSERT INTO articles(kind, slug, status, author_id) VALUES (:k, :s, 'published', :u) RETURNING id"),
        {"k": body.kind, "s": f"art-{uuid.uuid4().hex[:8]}", "u": user.id},
    ).scalar()
    db.execute(
        text("INSERT INTO article_translations(article_id, lang, title, body, cover_key) VALUES (:a, 'vi', :t, :b, :c)"),
        {"a": aid, "t": body.title_vi.strip(), "b": body.body_vi.strip(), "c": body.cover_url},
    )
    db.execute(
        text("INSERT INTO article_translations(article_id, lang, title, body, cover_key) VALUES (:a, 'en', :t, :b, :c)"),
        {"a": aid, "t": (body.title_en or body.title_vi).strip(), "b": (body.body_en or body.body_vi).strip(), "c": body.cover_url},
    )
    _audit_admin(db, user, "article", aid, "created", None, {"title": body.title_vi})
    db.commit()
    return {"id": str(aid)}


@router.delete("/articles/{aid}", status_code=204)
def delete_article(aid: str, db: Db, user: Account):
    _require_admin(user, write=True)
    db.execute(text("DELETE FROM articles WHERE id=:id"), {"id": uuid.UUID(aid)})
    db.commit()


# ---- Campaigns, Agent logs, Audit log ----------------------------------------
@router.get("/campaigns")
def list_campaigns(db: Db, user: Account):
    _require_admin(user)
    rows = db.execute(
        text("""
            SELECT c.id, c.plan, c.budget, c.start_at, c.end_at, c.status, c.created_at,
                   m.business_name AS merchant_name, tv.name AS poi_name
            FROM campaigns c
            JOIN merchants m ON m.id=c.merchant_id
            JOIN pois p ON p.id=c.poi_id
            LEFT JOIN poi_translations tv ON tv.poi_id=p.id AND tv.lang='vi'
            ORDER BY (c.status='pending') DESC, c.created_at DESC
        """)
    ).mappings()
    return [
        {**dict(r), "id": str(r["id"]), "start_at": r["start_at"].isoformat(), "end_at": r["end_at"].isoformat(), "created_at": r["created_at"].isoformat()}
        for r in rows
    ]


@router.post("/campaigns/{cid}:approve")
def approve_campaign(cid: str, db: Db, user: Account):
    _require_admin(user, write=True)
    db.execute(text("UPDATE campaigns SET status='approved', approved_by=:u WHERE id=:id"), {"u": user.id, "id": uuid.UUID(cid)})
    _audit_admin(db, user, "campaign", cid, "approved")
    db.commit()
    return {"id": cid, "status": "approved"}


@router.post("/campaigns/{cid}:reject")
def reject_campaign(cid: str, db: Db, user: Account):
    _require_admin(user, write=True)
    db.execute(text("UPDATE campaigns SET status='rejected', approved_by=:u WHERE id=:id"), {"u": user.id, "id": uuid.UUID(cid)})
    _audit_admin(db, user, "campaign", cid, "rejected")
    db.commit()
    return {"id": cid, "status": "rejected"}


@router.get("/agent-logs")
def list_agent_logs(db: Db, user: Account, limit: Annotated[int, Query(ge=1, le=100)] = 50):
    _require_admin(user)
    rows = db.execute(
        text("""
            SELECT j.id, j.kind, j.status, j.error, j.cost_tokens, j.cost_usd, j.created_at, j.started_at, j.ended_at,
                   (SELECT count(*) FROM agent_steps s WHERE s.job_id=j.id) AS step_count,
                   (SELECT avg(rating) FROM agent_feedback f WHERE f.job_id=j.id) AS avg_rating
            FROM agent_jobs j ORDER BY j.created_at DESC LIMIT :lim
        """),
        {"lim": limit},
    ).mappings()
    return [
        {
            **dict(r),
            "id": str(r["id"]),
            "cost_usd": float(r["cost_usd"] or 0),
            "avg_rating": float(r["avg_rating"]) if r["avg_rating"] is not None else None,
            "created_at": r["created_at"].isoformat(),
            "started_at": r["started_at"].isoformat() if r["started_at"] else None,
            "ended_at": r["ended_at"].isoformat() if r["ended_at"] else None,
        }
        for r in rows
    ]


@router.get("/audit-log")
def list_audit_log(db: Db, user: Account, limit: Annotated[int, Query(ge=1, le=200)] = 100):
    _require_admin(user)
    rows = db.execute(
        text("""
            SELECT l.id, l.entity, l.entity_id, l.action, l.before, l.after, l.at, u.email AS actor_email
            FROM admin_audit_log l
            LEFT JOIN users u ON u.id=l.actor_id
            ORDER BY l.at DESC LIMIT :lim
        """),
        {"lim": limit},
    ).mappings()
    return [
        {**dict(r), "id": str(r["id"]), "entity_id": str(r["entity_id"]) if r["entity_id"] else None, "at": r["at"].isoformat()}
        for r in rows
    ]
