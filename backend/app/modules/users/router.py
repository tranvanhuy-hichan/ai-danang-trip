from datetime import datetime, timezone
from typing import Literal

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field
from sqlalchemy import text, update
from sqlalchemy.orm import Session

from app.core.db import get_db
from app.modules.auth.deps import current_user
from app.modules.auth.models import RefreshToken, User
from app.modules.auth.schemas import UpdateMeIn, UserOut
from app.modules.auth.service import to_user_out

router = APIRouter(tags=["users"])

ConsentType = Literal["location", "notification", "receipt_storage", "personalization"]


class ConsentsIn(BaseModel):
    consents: dict[ConsentType, bool]


class PreferencesIn(BaseModel):
    interests: dict[str, int | float] = Field(default_factory=dict)
    dietary: list[str] = Field(default_factory=list, max_length=20)
    default_pace: Literal["relaxed", "normal", "busy"] | None = None
    default_transport: str | None = Field(default=None, max_length=40)
    preferred_currency: str = Field(default="VND", min_length=3, max_length=6)


class DeviceTokenIn(BaseModel):
    token: str = Field(min_length=10, max_length=500)
    platform: Literal["ios", "android", "web"] = "android"


@router.get("/me", response_model=UserOut)
def get_me(user: User = Depends(current_user)):
    return to_user_out(user)


@router.patch("/me", response_model=UserOut)
def update_me(body: UpdateMeIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    if body.display_name is not None:
        user.display_name = body.display_name.strip()
    if body.language is not None:
        user.language = body.language
    db.add(user)
    db.commit()
    return to_user_out(user)


@router.delete("/me", status_code=204)
def delete_me(user: User = Depends(current_user), db: Session = Depends(get_db)):
    now = datetime.now(timezone.utc)
    user.status = "deleted"
    user.deleted_at = now
    user.email = f"deleted-{user.id}@deleted.local" if user.email else None
    db.execute(update(RefreshToken).where(RefreshToken.user_id == user.id, RefreshToken.revoked_at.is_(None)).values(revoked_at=now))
    db.add(user)
    db.commit()


@router.get("/me/export")
def export_me(user: User = Depends(current_user), db: Session = Depends(get_db)):
    trips = [
        dict(r)
        for r in db.execute(
            text("SELECT id, title, start_date, end_date, budget_total, status, client_itinerary FROM trips WHERE user_id=:u AND deleted_at IS NULL"),
            {"u": user.id},
        ).mappings()
    ]
    saved = [
        dict(r)
        for r in db.execute(
            text("SELECT ref_kind, ref_id, created_at FROM saved_items WHERE user_id=:u"),
            {"u": user.id},
        ).mappings()
    ]
    consents = [
        dict(r)
        for r in db.execute(
            text("SELECT DISTINCT ON (type) type, granted, at FROM consents WHERE user_id=:u ORDER BY type, at DESC"),
            {"u": user.id},
        ).mappings()
    ]
    return {
        "user": to_user_out(user).model_dump(),
        "trips": trips,
        "saved_items": saved,
        "consents": consents,
    }


@router.get("/me/consents")
def get_consents(user: User = Depends(current_user), db: Session = Depends(get_db)):
    rows = db.execute(
        text("SELECT DISTINCT ON (type) type, granted FROM consents WHERE user_id=:u ORDER BY type, at DESC"),
        {"u": user.id},
    ).mappings()
    return {r["type"]: r["granted"] for r in rows}


@router.put("/me/consents")
def put_consents(body: ConsentsIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    for kind, granted in body.consents.items():
        db.execute(
            text("INSERT INTO consents(user_id, type, granted) VALUES (:u, :t, :g)"),
            {"u": user.id, "t": kind, "g": granted},
        )
    db.commit()
    return get_consents(user, db)


@router.get("/me/preferences")
def get_preferences(user: User = Depends(current_user), db: Session = Depends(get_db)):
    row = db.execute(
        text("SELECT interests, dietary, default_pace, default_transport, preferred_currency FROM tourist_profiles WHERE user_id=:u"),
        {"u": user.id},
    ).mappings().first()
    if row is None:
        return {"interests": {}, "dietary": [], "default_pace": None, "default_transport": None, "preferred_currency": "VND"}
    return dict(row)


@router.put("/me/preferences")
def put_preferences(body: PreferencesIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    import json
    db.execute(
        text("""
            INSERT INTO tourist_profiles(user_id, interests, dietary, default_pace, default_transport, preferred_currency)
            VALUES (:u, CAST(:i AS jsonb), :d, :p, :t, :c)
            ON CONFLICT (user_id) DO UPDATE SET
                interests=EXCLUDED.interests,
                dietary=EXCLUDED.dietary,
                default_pace=EXCLUDED.default_pace,
                default_transport=EXCLUDED.default_transport,
                preferred_currency=EXCLUDED.preferred_currency,
                updated_at=now()
        """),
        {
            "u": user.id,
            "i": json.dumps(body.interests),
            "d": body.dietary,
            "p": body.default_pace,
            "t": body.default_transport,
            "c": body.preferred_currency.upper(),
        },
    )
    db.commit()
    return get_preferences(user, db)


@router.put("/me/device-token", status_code=204)
def put_device_token(body: DeviceTokenIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    # Lưu token thiết bị gần nhất vào refresh_tokens.device để worker có thể gửi push khi có FCM.
    db.execute(
        text("UPDATE refresh_tokens SET device=:d WHERE id=(SELECT id FROM refresh_tokens WHERE user_id=:u AND revoked_at IS NULL ORDER BY created_at DESC LIMIT 1)"),
        {"u": user.id, "d": f"{body.platform}:{body.token}"},
    )
    db.commit()
