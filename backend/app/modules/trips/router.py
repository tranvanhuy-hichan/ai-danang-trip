from datetime import date
from typing import Annotated, Any
from uuid import NAMESPACE_URL, uuid5
import json

from fastapi import APIRouter, Depends, Path
from pydantic import BaseModel, Field, model_validator
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.core.db import get_db
from app.core.errors import AppError
from app.modules.auth.deps import current_user
from app.modules.auth.models import User

router = APIRouter(tags=["trips"])
Db = Annotated[Session, Depends(get_db)]
Account = Annotated[User, Depends(current_user)]
TripKey = Annotated[str, Path(pattern=r"^[A-Za-z0-9_-]{1,64}$")]


class Day(BaseModel):
    date: date
    theme: str = Field(max_length=300)
    items: list[dict[str, Any]] = Field(max_length=50)
    rainy: bool = False


class Snapshot(BaseModel):
    title: str = Field(min_length=1, max_length=300)
    budget: int = Field(ge=0, le=10**12)
    adults: int = Field(ge=0, le=100)
    children: int = Field(ge=0, le=100)
    stroller: bool = False
    days: list[Day] = Field(min_length=1, max_length=31)
    expenses: list[dict[str, Any]] = Field(default_factory=list, max_length=500)
    proposals: list[dict[str, Any]] = Field(default_factory=list, max_length=100)

    @model_validator(mode="after")
    def validate_days(self):
        start = self.days[0].date
        if any((day.date - start).days != index for index, day in enumerate(self.days)):
            raise ValueError("Trip days must be consecutive")
        return self


def trip_id(user, key):
    return uuid5(NAMESPACE_URL, f"danangtrip:{user.id}:{key}")


@router.get("/trips")
def list_trips(db: Db, user: Account):
    return list(db.execute(text("""
        SELECT DISTINCT ON (t.id) t.client_itinerary
        FROM trips t
        LEFT JOIN trip_members tm ON tm.trip_id=t.id
        WHERE (t.user_id=:uid OR tm.user_id=:uid) AND t.deleted_at IS NULL AND t.client_itinerary IS NOT NULL
        ORDER BY t.id, t.created_at DESC
    """), {"uid": user.id}).scalars())


@router.get("/trips/{key}")
def get_trip(key: TripKey, db: Db, user: Account):
    trip = db.execute(text("""
        SELECT client_itinerary FROM trips
        WHERE id=:id AND user_id=:uid AND deleted_at IS NULL
    """), {"id": trip_id(user, key), "uid": user.id}).scalar()
    if trip is None:
        raise AppError("trip_not_found", "Trip not found", 404)
    return trip


@router.put("/trips/{key}", status_code=204)
def set_trip(key: TripKey, body: Snapshot, db: Db, user: Account):
    snapshot = json.dumps({**body.model_dump(mode="json"), "id": key}, ensure_ascii=False)
    if len(snapshot.encode()) > 256_000:
        raise AppError("trip_too_large", "Itinerary is too large", 422)
    result = db.execute(text("""
        INSERT INTO trips(id,user_id,destination_id,title,start_date,end_date,budget_total,
                          adults,children,mobility_limited,status,client_itinerary)
        SELECT :id,:uid,d.id,:title,:start,:end,:budget,:adults,
               CAST(:children AS jsonb),:stroller,'planned',CAST(:snapshot AS jsonb)
        FROM destinations d WHERE d.code='danang'
        ON CONFLICT (id) DO UPDATE SET title=EXCLUDED.title,
          start_date=EXCLUDED.start_date,end_date=EXCLUDED.end_date,
          budget_total=EXCLUDED.budget_total,adults=EXCLUDED.adults,children=EXCLUDED.children,
          mobility_limited=EXCLUDED.mobility_limited,client_itinerary=EXCLUDED.client_itinerary,
          deleted_at=NULL
        WHERE trips.user_id=EXCLUDED.user_id
        RETURNING id
    """), {
        "id": trip_id(user, key), "uid": user.id, "title": body.title,
        "start": body.days[0].date, "end": body.days[-1].date, "budget": body.budget,
        "adults": body.adults, "children": json.dumps([{}] * body.children),
        "stroller": body.stroller, "snapshot": snapshot,
    }).scalar()
    if result is None:
        raise AppError("trip_unavailable", "Trip could not be saved", 409)
    db.commit()


@router.delete("/trips/{key}", status_code=204)
def delete_trip(key: TripKey, db: Db, user: Account):
    db.execute(text("UPDATE trips SET deleted_at=now() WHERE id=:id AND user_id=:uid AND deleted_at IS NULL"),
               {"id": trip_id(user, key), "uid": user.id})
    db.commit()


class MemberIn(BaseModel):
    email: str | None = Field(default=None, max_length=160)
    name: str | None = Field(default=None, max_length=80)
    age: int | None = Field(default=None, ge=0, le=120)


@router.get("/trips/{key}/members")
def list_members(key: TripKey, db: Db, user: Account):
    tid = trip_id(user, key)
    rows = db.execute(
        text("""
            SELECT tm.id, tm.name, tm.age, tm.role, u.email, u.display_name
            FROM trip_members tm
            LEFT JOIN users u ON u.id=tm.user_id
            WHERE tm.trip_id=:t
            ORDER BY (tm.role='owner') DESC, tm.id
        """),
        {"t": tid},
    ).mappings()
    return [
        {
            "id": str(r["id"]),
            "name": r["display_name"] or r["name"] or r["email"] or "Member",
            "email": r["email"],
            "age": r["age"],
            "role": r["role"],
        }
        for r in rows
    ]


@router.post("/trips/{key}/members", status_code=201)
def add_member(key: TripKey, body: MemberIn, db: Db, user: Account):
    tid = trip_id(user, key)
    owns = db.execute(text("SELECT 1 FROM trips WHERE id=:id AND user_id=:u AND deleted_at IS NULL"), {"id": tid, "u": user.id}).scalar()
    if not owns:
        raise AppError("trip_not_found", "Trip not found", 404)
    uid = None
    display = body.name
    if body.email and body.email.strip():
        u = db.execute(text("SELECT id, display_name FROM users WHERE lower(email)=:e AND deleted_at IS NULL"), {"e": body.email.strip().lower()}).mappings().first()
        if u:
            uid = u["id"]
            display = display or u["display_name"]
    mid = db.execute(
        text("INSERT INTO trip_members(trip_id, user_id, name, age, role) VALUES (:t, :u, :n, :a, 'member') RETURNING id"),
        {"t": tid, "u": uid, "n": (display or body.email or "Member").strip(), "a": body.age},
    ).scalar()
    db.commit()
    return {"id": str(mid)}


@router.delete("/trips/{key}/members/{mid}", status_code=204)
def remove_member(key: TripKey, mid: str, db: Db, user: Account):
    import uuid
    tid = trip_id(user, key)
    db.execute(
        text("DELETE FROM trip_members tm USING trips t WHERE tm.id=:m AND tm.trip_id=t.id AND t.id=:t AND t.user_id=:u"),
        {"m": uuid.UUID(mid), "t": tid, "u": user.id},
    )
    db.commit()
