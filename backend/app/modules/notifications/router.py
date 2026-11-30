from typing import Annotated
import uuid

from fastapi import APIRouter, Depends, Query
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.core.db import get_db
from app.core.errors import AppError
from app.modules.auth.deps import current_user
from app.modules.auth.models import User

router = APIRouter(tags=["notifications"])
Db = Annotated[Session, Depends(get_db)]
Account = Annotated[User, Depends(current_user)]


@router.get("/notifications")
def list_notifications(db: Db, user: Account, limit: Annotated[int, Query(ge=1, le=100)] = 50):
    rows = db.execute(
        text("""
            SELECT id, kind, payload, channel, read_at, created_at
            FROM notifications
            WHERE user_id=:u
            ORDER BY created_at DESC
            LIMIT :lim
        """),
        {"u": user.id, "lim": limit},
    ).mappings()
    return [
        {
            "id": str(r["id"]),
            "kind": r["kind"],
            "payload": r["payload"] or {},
            "channel": r["channel"],
            "read": r["read_at"] is not None,
            "read_at": r["read_at"].isoformat() if r["read_at"] else None,
            "created_at": r["created_at"].isoformat(),
        }
        for r in rows
    ]


@router.post("/notifications/{notif_id}:read", status_code=204)
def mark_read(notif_id: str, db: Db, user: Account):
    try:
        nid = uuid.UUID(notif_id)
    except ValueError as e:
        raise AppError("not_found", "Notification not found", 404) from e
    updated = db.execute(
        text("UPDATE notifications SET read_at=COALESCE(read_at, now()) WHERE id=:id AND user_id=:u RETURNING id"),
        {"id": nid, "u": user.id},
    ).scalar()
    if updated is None:
        raise AppError("not_found", "Notification not found", 404)
    db.commit()


@router.post("/notifications:read-all", status_code=204)
def mark_all_read(db: Db, user: Account):
    db.execute(
        text("UPDATE notifications SET read_at=now() WHERE user_id=:u AND read_at IS NULL"),
        {"u": user.id},
    )
    db.commit()
