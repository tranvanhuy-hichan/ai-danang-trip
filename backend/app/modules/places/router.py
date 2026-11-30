"""Thêm / sửa / xoá địa điểm cho đối tác (merchant) và quản trị (admin), kèm ký upload ảnh Cloudinary.

Luồng: merchant tạo -> `pending_review` -> admin duyệt (`approved`) mới hiện cho du khách.
Admin tạo/sửa thì được duyệt ngay. Ảnh do app tải thẳng lên Cloudinary bằng chữ ký từ `/uploads/sign`.
"""
import hashlib
import json
import re
import time
import unicodedata
import uuid
from typing import Annotated, Literal

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field, HttpUrl
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.db import get_db
from app.core.errors import AppError
from app.modules.auth.deps import current_user
from app.modules.auth.models import User

router = APIRouter(tags=["places"])
Db = Annotated[Session, Depends(get_db)]
Account = Annotated[User, Depends(current_user)]

PlaceType = Literal["restaurant", "cafe", "attraction", "craft_village", "hotel", "spa", "shopping", "beach", "temple", "museum", "market", "activity", "other"]
TYPE_TAGS = {"restaurant": ["food", "local"], "cafe": ["food", "coffee", "relax"], "craft_village": ["culture", "craft", "shopping"],
             "shopping": ["shopping"], "beach": ["beach", "nature"], "temple": ["culture", "history"], "museum": ["culture", "history"],
             "market": ["food", "local", "shopping"], "attraction": ["culture", "scenic"], "activity": ["adventure"]}
UPLOAD_FOLDER = "aitrip/places"
MAX_PHOTOS = 6


class DayHoursIn(BaseModel):
    weekday: int = Field(ge=0, le=6)
    open: str = Field(default="08:00", pattern=r"^\d{2}:\d{2}$")
    close: str = Field(default="22:00", pattern=r"^\d{2}:\d{2}$")
    is_closed: bool = False


class PlaceIn(BaseModel):
    name: str = Field(min_length=3, max_length=160)
    type: PlaceType = "restaurant"
    address: str = Field(min_length=1, max_length=300)
    description: str = Field(default="", max_length=4000)
    price_level: int = Field(default=2, ge=1, le=4)
    price_min: int | None = Field(default=None, ge=0)
    price_max: int | None = Field(default=None, ge=0)
    open: str = Field(default="08:00", pattern=r"^\d{2}:\d{2}$")
    close: str = Field(default="22:00", pattern=r"^\d{2}:\d{2}$")
    weekly_hours: list[DayHoursIn] = Field(default_factory=list, max_length=7)
    amenities: list[str] = Field(default_factory=list, max_length=20)
    tags: list[str] = Field(default_factory=list, max_length=15)
    photos: list[HttpUrl] = Field(default_factory=list, max_length=MAX_PHOTOS)
    lat: float | None = Field(default=None, ge=-90, le=90)
    lng: float | None = Field(default=None, ge=-180, le=180)
    submit: bool = True


class StatusNowIn(BaseModel):
    status_now: Literal["open", "closed_today", "sold_out"]


class ReviewIn(BaseModel):
    approve: bool
    reason: str | None = None


def _is_partner(user: User) -> bool:
    return user.role in ("merchant", "admin")


def _require_partner(user: User) -> None:
    if not _is_partner(user):
        raise AppError("forbidden", "Only partners can manage places", 403)


def _slugify(name: str) -> str:
    base = unicodedata.normalize("NFKD", name.replace("đ", "d").replace("Đ", "D")).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", "-", base.lower()).strip("-")[:60] or "place"


def _check_photos(photos: list[HttpUrl]) -> list[str]:
    cloud = get_settings().cloudinary_cloud_name
    urls = [str(p) for p in photos]
    prefix = f"https://res.cloudinary.com/{cloud}/"
    if cloud and any(not u.startswith(prefix) for u in urls):
        raise AppError("invalid_photo", "Photos must be uploaded to the app's Cloudinary", 422)
    return urls


def _merchant_id(db: Session, user: User) -> uuid.UUID | None:
    if user.role != "merchant":
        return None
    mid = db.execute(text("SELECT id FROM merchants WHERE owner_user_id=:u AND deleted_at IS NULL ORDER BY created_at LIMIT 1"), {"u": user.id}).scalar()
    if mid is None:
        mid = db.execute(text("""INSERT INTO merchants(owner_user_id, business_name, email, verification_status)
            VALUES (:u,:n,:e,'unverified') RETURNING id"""), {"u": user.id, "n": user.display_name or user.email or "Merchant", "e": user.email}).scalar()
    return mid


OUT = """
SELECT p.id, p.slug, p.type, p.address, p.area_code, p.price_level, p.status, p.merchant_id, p.source,
       COALESCE(p.metadata->>'status_now', 'open') AS status_now,
       ST_Y(p.location::geometry) AS lat, ST_X(p.location::geometry) AS lng,
       tv.name, tv.description,
       (SELECT to_char(open_time,'HH24:MI') FROM poi_hours WHERE poi_id=p.id AND NOT is_closed ORDER BY weekday LIMIT 1) AS open,
       (SELECT to_char(close_time,'HH24:MI') FROM poi_hours WHERE poi_id=p.id AND NOT is_closed ORDER BY weekday LIMIT 1) AS close,
       COALESCE((SELECT array_agg(amenity_code ORDER BY amenity_code) FROM poi_amenities WHERE poi_id=p.id), '{}') AS amenities,
       COALESCE((SELECT jsonb_agg(storage_key ORDER BY sort, created_at) FROM poi_media WHERE poi_id=p.id AND kind='image'), '[]'::jsonb) AS photos,
       COALESCE((SELECT sum(views)::int FROM poi_stats_daily WHERE poi_id=p.id), 0) AS views,
       COALESCE((SELECT sum(saves)::int FROM poi_stats_daily WHERE poi_id=p.id), 0) AS saves,
       COALESCE((SELECT sum(adds)::int FROM poi_stats_daily WHERE poi_id=p.id), 0) AS adds,
       (SELECT diff->>'reason' FROM poi_audit_log WHERE poi_id=p.id AND action='rejected' ORDER BY at DESC LIMIT 1) AS reject_reason
FROM pois p LEFT JOIN poi_translations tv ON tv.poi_id=p.id AND tv.lang='vi'
WHERE p.deleted_at IS NULL
"""


def _row(db: Session, key: str, user: User) -> dict:
    """Lấy một địa điểm theo id/slug; merchant chỉ thấy địa điểm của mình."""
    rows = [dict(r) for r in db.execute(text(OUT + " AND (CAST(p.id AS text)=:k OR p.slug=:k)"), {"k": key}).mappings()]
    if not rows:
        raise AppError("poi_not_found", "Place not found", 404)
    row = rows[0]
    if user.role != "admin" and row["merchant_id"] != _merchant_id(db, user):
        raise AppError("forbidden", "This place belongs to another partner", 403)
    return row


def _write_children(db: Session, poi_id, body: PlaceIn, photos: list[str]) -> None:
    db.execute(text("""INSERT INTO poi_translations(poi_id, lang, name, description) VALUES (:p,'vi',:n,:d)
        ON CONFLICT (poi_id, lang) DO UPDATE SET name=EXCLUDED.name, description=EXCLUDED.description, updated_at=now()"""),
        {"p": poi_id, "n": body.name.strip(), "d": body.description.strip()})
    db.execute(text("DELETE FROM poi_hours WHERE poi_id=:p"), {"p": poi_id})
    if body.weekly_hours:
        for h in body.weekly_hours:
            db.execute(text("INSERT INTO poi_hours(poi_id, weekday, open_time, close_time, is_closed) VALUES (:p,:d,:o,:c,:ic)"),
                       {"p": poi_id, "d": h.weekday, "o": h.open, "c": h.close, "ic": h.is_closed})
    else:
        for day in range(7):
            db.execute(text("INSERT INTO poi_hours(poi_id, weekday, open_time, close_time) VALUES (:p,:d,:o,:c)"),
                       {"p": poi_id, "d": day, "o": body.open, "c": body.close})
    if body.price_min is not None:
        db.execute(text("DELETE FROM poi_prices WHERE poi_id=:p AND source='merchant'"), {"p": poi_id})
        db.execute(text("INSERT INTO poi_prices(poi_id, kind, name, amount, source) VALUES (:p,'avg_meal','Standard',:a,'merchant')"),
                   {"p": poi_id, "a": body.price_min})
    db.execute(text("DELETE FROM poi_amenities WHERE poi_id=:p"), {"p": poi_id})
    for code in sorted(set(body.amenities)):
        db.execute(text("INSERT INTO poi_amenities(poi_id, amenity_code) VALUES (:p,:a)"), {"p": poi_id, "a": code[:40]})
    db.execute(text("DELETE FROM poi_tags WHERE poi_id=:p"), {"p": poi_id})
    tag_codes = body.tags or TYPE_TAGS.get(body.type, ["culture"])
    db.execute(text("""INSERT INTO poi_tags(poi_id, tag_id) SELECT :p, id FROM tags WHERE code = ANY(CAST(:codes AS text[]))"""),
               {"p": poi_id, "codes": tag_codes})
    db.execute(text("DELETE FROM poi_media WHERE poi_id=:p"), {"p": poi_id})
    for i, url in enumerate(photos):
        db.execute(text("INSERT INTO poi_media(poi_id, kind, storage_key, sort, status) VALUES (:p,'image',:u,:s,'approved')"),
                   {"p": poi_id, "u": url, "s": i})


def _audit(db: Session, poi_id, user: User, action: str, reason: str | None = None) -> None:
    db.execute(text("INSERT INTO poi_audit_log(poi_id, actor_id, action, diff) VALUES (:p,:a,:x,CAST(:d AS jsonb))"),
               {"p": poi_id, "a": user.id, "x": action, "d": json.dumps({"reason": reason})})


@router.post("/uploads/sign")
def sign_upload(user: Account):
    """Chữ ký để app tải ảnh thẳng lên Cloudinary (secret không rời khỏi server)."""
    _require_partner(user)
    s = get_settings()
    secret = s.cloudinary_api_secret.get_secret_value()
    if not (s.cloudinary_cloud_name and s.cloudinary_api_key and secret):
        raise AppError("upload_unavailable", "Image upload is not configured", 503)
    ts = int(time.time())
    signature = hashlib.sha1(f"folder={UPLOAD_FOLDER}&timestamp={ts}{secret}".encode()).hexdigest()
    return {"cloud_name": s.cloudinary_cloud_name, "api_key": s.cloudinary_api_key, "timestamp": ts,
            "folder": UPLOAD_FOLDER, "signature": signature}


@router.get("/places/mine")
def my_places(db: Db, user: Account):
    """Merchant: địa điểm của mình. Admin: tất cả (chờ duyệt lên đầu)."""
    _require_partner(user)
    if user.role == "admin":
        rows = db.execute(text(OUT + " ORDER BY (p.status='pending_review') DESC, p.created_at DESC")).mappings()
    else:
        rows = db.execute(text(OUT + " AND p.merchant_id=:m ORDER BY p.created_at DESC"), {"m": _merchant_id(db, user)}).mappings()
    db.commit()
    return [dict(r) for r in rows]


@router.post("/places", status_code=201)
def create_place(body: PlaceIn, db: Db, user: Account):
    _require_partner(user)
    photos = _check_photos(body.photos)
    dest = db.execute(text("SELECT id FROM destinations WHERE code='danang'")).scalar()
    lat = body.lat if body.lat is not None else 16.0544
    lng = body.lng if body.lng is not None else 108.2200
    slug = f"{_slugify(body.name)}-{uuid.uuid4().hex[:6]}"
    admin = user.role == "admin"
    init_status = "approved" if admin else ("pending_review" if body.submit else "draft")
    poi_id = db.execute(text("""INSERT INTO pois(destination_id, merchant_id, type, slug, location, address, price_level, status, source)
        VALUES (:d,:m,:t,:s, ST_SetSRID(ST_MakePoint(:lng,:lat),4326)::geography, :a, :pl, :st, :src) RETURNING id"""),
        {"d": dest, "m": _merchant_id(db, user), "t": body.type, "s": slug, "lng": lng, "lat": lat, "a": body.address.strip(),
         "pl": body.price_level, "st": init_status, "src": "admin" if admin else "merchant"}).scalar()
    _write_children(db, poi_id, body, photos)
    _audit(db, poi_id, user, "created")
    db.commit()
    return _row(db, str(poi_id), user)


@router.put("/places/{key}")
def update_place(key: str, body: PlaceIn, db: Db, user: Account):
    _require_partner(user)
    row = _row(db, key, user)
    photos = _check_photos(body.photos)
    # Merchant sửa -> gửi duyệt lại; admin sửa -> giữ trạng thái hiện tại.
    status = row["status"] if user.role == "admin" else "pending_review"
    params = {"id": row["id"], "t": body.type, "a": body.address.strip(), "pl": body.price_level, "st": status}
    sql = "UPDATE pois SET type=:t, address=:a, price_level=:pl, status=:st, updated_at=now()"
    if body.lat is not None and body.lng is not None:
        sql += ", location=ST_SetSRID(ST_MakePoint(:lng,:lat),4326)::geography"
        params.update(lat=body.lat, lng=body.lng)
    db.execute(text(sql + " WHERE id=:id"), params)
    _write_children(db, row["id"], body, photos)
    _audit(db, row["id"], user, "updated")
    db.commit()
    return _row(db, str(row["id"]), user)


@router.delete("/places/{key}", status_code=204)
def delete_place(key: str, db: Db, user: Account):
    _require_partner(user)
    row = _row(db, key, user)
    db.execute(text("UPDATE pois SET deleted_at=now(), updated_at=now() WHERE id=:id"), {"id": row["id"]})
    _audit(db, row["id"], user, "deleted")
    db.commit()


@router.post("/places/{key}:submit")
def submit_place(key: str, db: Db, user: Account):
    _require_partner(user)
    row = _row(db, key, user)
    db.execute(text("UPDATE pois SET status='pending_review', updated_at=now() WHERE id=:id"), {"id": row["id"]})
    _audit(db, row["id"], user, "submitted")
    db.commit()
    return _row(db, str(row["id"]), user)


@router.patch("/places/{key}/status-now")
def set_status_now(key: str, body: StatusNowIn, db: Db, user: Account):
    _require_partner(user)
    row = _row(db, key, user)
    db.execute(
        text("UPDATE pois SET metadata=jsonb_set(COALESCE(metadata,'{}'::jsonb), '{status_now}', CAST(:v AS jsonb)), updated_at=now() WHERE id=:id"),
        {"id": row["id"], "v": json.dumps(body.status_now)},
    )
    _audit(db, row["id"], user, "status_now", body.status_now)
    db.commit()
    return _row(db, str(row["id"]), user)


@router.post("/places/{key}/review")
def review_place(key: str, body: ReviewIn, db: Db, user: Account):
    if user.role != "admin":
        raise AppError("forbidden", "Admin only", 403)
    row = _row(db, key, user)
    db.execute(text("UPDATE pois SET status=:s, updated_at=now() WHERE id=:id"),
               {"s": "approved" if body.approve else "rejected", "id": row["id"]})
    _audit(db, row["id"], user, "approved" if body.approve else "rejected", body.reason)
    db.commit()
    return _row(db, str(row["id"]), user)
