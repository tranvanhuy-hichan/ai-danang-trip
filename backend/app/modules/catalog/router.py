from datetime import date
from typing import Annotated

from fastapi import APIRouter, Depends, Query
from sqlalchemy import text
from sqlalchemy.orm import Session

from agent_mcp.server import get_events
from app.core.db import get_db
from app.core.errors import AppError
from app.modules.auth.deps import current_user
from app.modules.auth.models import User

router = APIRouter(tags=["catalog"])
Db = Annotated[Session, Depends(get_db)]
Account = Annotated[User, Depends(current_user)]

CATALOG = """
SELECT p.*, en.description AS description_en, en.story AS story_en,
       COALESCE(hours.schedule, '[]'::jsonb) AS schedule,
       COALESCE(prices.items, '[]'::jsonb) AS prices,
       COALESCE(media.urls, '[]'::jsonb) AS photos
FROM agent.pois p
LEFT JOIN poi_translations en ON en.poi_id=p.id AND en.lang='en'
LEFT JOIN LATERAL (
  SELECT jsonb_agg(jsonb_build_object('weekday', weekday, 'open', open_time,
        'close', close_time, 'closed', is_closed) ORDER BY weekday) AS schedule
  FROM poi_hours WHERE poi_id=p.id
) hours ON true
LEFT JOIN LATERAL (
  SELECT jsonb_agg(jsonb_build_object('kind',kind,'amount',amount,'child_amount',child_amount,
        'name',name) ORDER BY amount) AS items
  FROM poi_prices WHERE poi_id=p.id
) prices ON true
LEFT JOIN LATERAL (
  SELECT jsonb_agg(storage_key ORDER BY sort, created_at) AS urls
  FROM poi_media WHERE poi_id=p.id AND kind='image' AND status='approved'
) media ON true
"""
SEARCH = """
unaccent(lower(concat_ws(' ', p.name, p.name_en, p.area_code, p.type, array_to_string(p.tags, ' '))))
"""

def catalog(db, where="", order="p.popularity DESC, p.slug", **params):
    return [dict(row) for row in db.execute(text(
        f"{CATALOG} {where} ORDER BY {order}"
    ), params).mappings()]


@router.get("/pois")
def places(
    db: Db,
    type: str | None = None,
    tags: Annotated[list[str] | None, Query()] = None,
    family_friendly: bool = False,
    stroller: bool = False,
    indoor: bool = False,
    open_now: bool = False,
    limit: Annotated[int, Query(ge=1, le=100)] = 100,
    offset: Annotated[int, Query(ge=0)] = 0,
):
    conditions = ["true"]
    params = {"limit": limit, "offset": offset}
    if type:
        conditions.append("p.type=:type")
        params["type"] = type
    if tags:
        conditions.append("p.tags @> CAST(:tags AS text[])")
        params["tags"] = tags
    if family_friendly:
        conditions.append("p.family_score>=70")
    if stroller:
        conditions.append("'stroller_ok'=ANY(p.amenities)")
    if indoor:
        conditions.append("NOT p.is_outdoor")
    if open_now:
        conditions.append("""
          EXISTS (SELECT 1 FROM poi_hours h
          CROSS JOIN (SELECT now() AT TIME ZONE 'Asia/Ho_Chi_Minh' AS local) t
          WHERE h.poi_id=p.id AND NOT h.is_closed AND
          ((h.weekday=EXTRACT(DOW FROM local) AND h.open_time<=local::time
            AND (h.close_time>local::time OR h.close_time<=h.open_time))
           OR (h.weekday=MOD(CAST(EXTRACT(DOW FROM local) AS int)+6,7)
               AND h.close_time<=h.open_time AND local::time<h.close_time)))
        """)
    return catalog(db, "WHERE " + " AND ".join(conditions), "p.popularity DESC, p.slug LIMIT :limit OFFSET :offset", **params)


@router.get("/pois/search")
def search(db: Db, q: Annotated[str, Query(min_length=1, max_length=120)]):
    tokens = q.split()
    if not tokens:
        return []
    conditions = [f"strpos({SEARCH}, unaccent(lower(:word{i})))>0" for i in range(len(tokens))]
    return catalog(db, "WHERE " + " AND ".join(conditions), **{f"word{i}": token for i, token in enumerate(tokens)})


@router.get("/pois/nearby")
def nearby(db: Db, lat: Annotated[float, Query(ge=-90, le=90)], lng: Annotated[float, Query(ge=-180, le=180)],
           radius: Annotated[int, Query(ge=1, le=50000)] = 3000):
    point = "ST_SetSRID(ST_MakePoint(:lng,:lat),4326)::geography"
    return catalog(db, f"JOIN pois raw ON raw.id=p.id WHERE ST_DWithin(raw.location,{point},:radius)",
                   f"ST_Distance(raw.location,{point}), p.slug LIMIT 50", lat=lat, lng=lng, radius=radius)


@router.get("/pois/{slug}")
def place(slug: str, db: Db):
    results = catalog(db, "WHERE p.slug=:slug OR CAST(p.id AS text)=:slug", slug=slug)
    if not results:
        raise AppError("poi_not_found", "Place not found", 404)
    return results[0]


@router.get("/saved")
def saved(db: Db, user: Account):
    return catalog(
        db, "JOIN saved_items s ON s.ref_id=p.id WHERE s.user_id=:uid AND s.ref_kind='poi'",
        "s.created_at DESC, p.slug", uid=user.id,
    )


@router.put("/saved/{slug}", status_code=204)
def save(slug: str, db: Db, user: Account):
    poi_id = db.execute(text("SELECT id FROM agent.pois WHERE slug=:slug"), {"slug": slug}).scalar()
    if poi_id is None:
        raise AppError("poi_not_found", "Place not found", 404)
    db.execute(text("""
        INSERT INTO saved_items(user_id, ref_kind, ref_id) VALUES (:uid,'poi',:poi)
        ON CONFLICT (user_id,ref_kind,ref_id) DO NOTHING
        """), {"uid": user.id, "poi": poi_id})
    db.commit()


@router.delete("/saved/{slug}", status_code=204)
def unsave(slug: str, db: Db, user: Account):
    db.execute(text("""
        DELETE FROM saved_items WHERE user_id=:uid AND ref_kind='poi'
        AND ref_id=(SELECT id FROM pois WHERE slug=:slug)
        """), {"uid": user.id, "slug": slug})
    db.commit()


@router.get("/events")
def events(start: date, end: date):
    if end < start or (end - start).days >= 60:
        raise AppError("invalid_dates", "Use a date range of at most 60 days", 422)
    result = get_events(start.isoformat(), end.isoformat())
    if "error" in result:
        raise AppError("events_unavailable", "Events are unavailable", 503)
    return result["rows"]
