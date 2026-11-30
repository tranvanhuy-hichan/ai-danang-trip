from datetime import date, datetime, timedelta, timezone
from typing import Annotated, Literal
import json

from fastapi import APIRouter, Depends, Query
from pydantic import BaseModel, Field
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


@router.get("/pois/{slug}/events")
def poi_events(slug: str, db: Db, lang: str = "vi"):
    from dateutil.rrule import rrulestr
    tz = timezone(timedelta(hours=7))
    now = datetime.now(tz)
    d0 = now.replace(hour=0, minute=0, second=0, microsecond=0)
    d1 = d0 + timedelta(days=31)
    rows = db.execute(
        text("""
            SELECT e.id, e.title_i18n, e.description_i18n, e.category, e.start_at, e.end_at, e.rrule,
                   to_char(e.time_of_day_start,'HH24:MI') AS time_start,
                   to_char(e.time_of_day_end,'HH24:MI') AS time_end
            FROM events e
            JOIN pois p ON p.id=e.poi_id
            WHERE (p.slug=:s OR CAST(p.id AS text)=:s) AND p.deleted_at IS NULL AND e.status='published'
            ORDER BY e.start_at
        """),
        {"s": slug},
    ).mappings().all()

    out = []
    for e in rows:
        start = e["start_at"].astimezone(tz)
        end = e["end_at"].astimezone(tz) if e["end_at"] else None
        dur = (end - start) if end else timedelta(0)
        if e["rrule"]:
            try:
                occ = rrulestr(e["rrule"], dtstart=start).between(d0 - dur, d1, inc=True)
            except Exception:
                occ = []
        else:
            occ = [start] if (start < d1 and (end or start) >= d0) else []
        t_i18n = e["title_i18n"] or {}
        d_i18n = e["description_i18n"] or {}
        out.append({
            "id": str(e["id"]),
            "title": t_i18n.get(lang) or t_i18n.get("vi") or t_i18n.get("en") or "",
            "description": d_i18n.get(lang) or d_i18n.get("vi") or d_i18n.get("en") or "",
            "category": e["category"],
            "rrule": e["rrule"],
            "start_at": start.isoformat(),
            "end_at": end.isoformat() if end else None,
            "from": e["time_start"],
            "to": e["time_end"],
            "upcoming_dates": sorted({o.date().isoformat() for o in occ[:10]}),
        })
    return out


class FeedEventIn(BaseModel):
    poi_id: str = Field(min_length=1, max_length=120)
    type: Literal["impression", "view", "save", "add_to_itinerary", "skip", "share"]
    ctx: dict = Field(default_factory=dict)


class PoiReportIn(BaseModel):
    reason: str = Field(min_length=5, max_length=1000)


@router.post("/feed/events", status_code=204)
def record_feed_event(body: FeedEventIn, db: Db, user: Account):
    poi_id = db.execute(
        text("SELECT id FROM pois WHERE deleted_at IS NULL AND (CAST(id AS text)=:k OR slug=:k)"),
        {"k": body.poi_id},
    ).scalar()
    if poi_id is None:
        return
    db.execute(
        text("INSERT INTO feed_events(user_id, poi_id, type, ctx) VALUES (:u, :p, :t, CAST(:c AS jsonb))"),
        {"u": user.id, "p": poi_id, "t": body.type, "c": json.dumps(body.ctx)},
    )
    col = {"impression": "impressions", "view": "views", "save": "saves", "add_to_itinerary": "adds"}.get(body.type)
    if col:
        db.execute(
            text(f"""
                INSERT INTO poi_stats_daily(poi_id, date, {col})
                VALUES (:p, CURRENT_DATE, 1)
                ON CONFLICT (poi_id, date) DO UPDATE SET {col} = poi_stats_daily.{col} + 1
            """),
            {"p": poi_id},
        )
    db.commit()


@router.post("/pois/{slug}/reports", status_code=201)
def report_poi(slug: str, body: PoiReportIn, db: Db, user: Account):
    poi_id = db.execute(
        text("SELECT id FROM pois WHERE deleted_at IS NULL AND (CAST(id AS text)=:k OR slug=:k)"),
        {"k": slug},
    ).scalar()
    if poi_id is None:
        raise AppError("poi_not_found", "Place not found", 404)
    rid = db.execute(
        text("INSERT INTO poi_reports(poi_id, user_id, reason) VALUES (:p, :u, :r) RETURNING id"),
        {"p": poi_id, "u": user.id, "r": body.reason.strip()},
    ).scalar()
    db.commit()
    return {"id": str(rid), "status": "open"}


@router.get("/articles")
def list_articles(db: Db, lang: str = "vi"):
    rows = db.execute(
        text("""
            SELECT a.id, a.kind, a.slug, a.created_at,
                   COALESCE(t.title, tv.title) AS title,
                   COALESCE(t.body, tv.body) AS body,
                   COALESCE(t.cover_key, tv.cover_key) AS cover_url
            FROM articles a
            LEFT JOIN article_translations t ON t.article_id=a.id AND t.lang=:l
            LEFT JOIN article_translations tv ON tv.article_id=a.id AND tv.lang='vi'
            WHERE a.status='published'
            ORDER BY a.created_at DESC LIMIT 20
        """),
        {"l": lang},
    ).mappings()
    return [{**dict(r), "id": str(r["id"]), "created_at": r["created_at"].isoformat()} for r in rows]
