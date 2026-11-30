import asyncio
from datetime import date, datetime, timedelta, timezone
import json
import math
import os
import re
from typing import Annotated, Any, Literal
import uuid

import httpx
from fastapi import APIRouter, Depends, Query
from fastapi.responses import StreamingResponse
from pydantic import BaseModel, Field
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.core.db import get_db
from app.core.errors import AppError
from app.modules.auth.deps import current_user
from app.modules.auth.models import User
from app.modules.trips.router import trip_id

router = APIRouter(tags=["planner"])
Db = Annotated[Session, Depends(get_db)]
Account = Annotated[User, Depends(current_user)]


def _haversine_km(lat1: float, lng1: float, lat2: float, lng2: float) -> float:
    r = 6371.0
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp = math.radians(lat2 - lat1)
    dl = math.radians(lng2 - lng1)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * r * math.atan2(math.sqrt(a), math.sqrt(1 - a))


# ---- 1. Parse Natural Language Request (F01) ---------------------------------
class ParseRequestIn(BaseModel):
    prompt: str = Field(min_length=2, max_length=2000)


@router.post("/trips/parse-request")
def parse_request(body: ParseRequestIn, user: Account):
    p = body.prompt.lower()
    days = 3
    m_days = re.search(r"(\d+)\s*(?:ngày|days?|d\b)", p)
    if m_days:
        days = max(1, min(14, int(m_days.group(1))))

    adults = 2
    m_adults = re.search(r"(\d+)\s*(?:người lớn|adults?|người|pax)", p)
    if m_adults:
        adults = max(1, min(20, int(m_adults.group(1))))

    children = 0
    m_kids = re.search(r"(\d+)\s*(?:bé|trẻ em|children|kids?)", p)
    if m_kids:
        children = max(0, min(10, int(m_kids.group(1))))

    budget = 10_000_000
    m_mil = re.search(r"(\d+(?:[.,]\d+)?)\s*(?:triệu|tr|m\b|million)", p)
    if m_mil:
        budget = int(float(m_mil.group(1).replace(",", ".")) * 1_000_000)

    interests = []
    kw = {
        "food": ["ăn", "ẩm thực", "hải sản", "mì quảng", "food", "eat", "cafe", "cà phê"],
        "beach": ["biển", "bãi", "beach", "sea", "mỹ khê"],
        "culture": ["văn hoá", "chùa", "bảo tàng", "làng nghề", "culture", "temple", "museum", "history"],
        "nature": ["núi", "sơn trà", "bà nà", "nature", "mountain", "waterfall"],
        "nightlife": ["đêm", "bar", "cầu rồng", "night", "chợ đêm"],
        "shopping": ["mua sắm", "chợ", "shopping", "market"],
    }
    for tag, words in kw.items():
        if any(w in p for w in words):
            interests.append(tag)
    if not interests:
        interests = ["food", "culture", "beach"]

    stroller = any(w in p for w in ("xe đẩy", "stroller", "em bé", "toddler", "wheelchair", "xe lăn"))
    pace = "relaxed" if any(w in p for w in ("thư giãn", "nhẹ nhàng", "relaxed", "slow")) else ("busy" if any(w in p for w in ("nhiều", "dày", "packed", "busy")) else "normal")

    return {
        "days": days,
        "adults": adults,
        "children_ages": [5] * children,
        "budget_total": budget,
        "interests": interests,
        "stroller": stroller,
        "pace": pace,
        "missing_fields": [] if m_days else ["start_date"],
    }


# ---- 2. Generate Itinerary + Agent Job & SSE (F02) ---------------------------
class GenerateIn(BaseModel):
    start_date: date
    end_date: date
    adults: int = Field(default=2, ge=1, le=50)
    children_ages: list[int] = Field(default_factory=list, max_length=20)
    budget_total: int = Field(default=10_000_000, ge=0)
    interests: list[str] = Field(default_factory=lambda: ["food", "beach", "culture"])
    stroller: bool = False
    pace: Literal["relaxed", "normal", "busy"] = "normal"
    title: str | None = None


@router.post("/trips/{key}/itineraries:generate")
def generate_itinerary(key: str, body: GenerateIn, db: Db, user: Account):
    num_days = max(1, min(14, (body.end_date - body.start_date).days + 1))
    tid = trip_id(user, key)

    job_id = db.execute(
        text("INSERT INTO agent_jobs(user_id, kind, status, input, started_at) VALUES (:u, 'generate', 'running', CAST(:i AS jsonb), now()) RETURNING id"),
        {"u": user.id, "i": json.dumps(body.model_dump(mode="json"))},
    ).scalar()

    # Step 1: S-search-poi (lọc cứng stroller, trạng thái duyệt, status_now)
    min_access = 60 if body.stroller else 0
    rows = db.execute(
        text("""
            SELECT p.id, p.slug, p.name, p.name_en, p.type, p.area_code, p.lat, p.lng,
                   p.price_level, p.family_score, p.accessibility_score, p.avg_duration_min,
                   p.is_outdoor, p.tags, p.amenities, p.popularity,
                   COALESCE((SELECT min(amount) FROM poi_prices pp WHERE pp.poi_id=p.id), p.price_level * 80000) AS est_cost
            FROM agent.pois p
            JOIN pois raw ON raw.id=p.id
            WHERE p.accessibility_score >= :ma
              AND COALESCE(raw.metadata->>'status_now', 'open') = 'open'
            ORDER BY p.popularity DESC
            LIMIT 80
        """),
        {"ma": min_access},
    ).mappings().all()

    db.execute(
        text("INSERT INTO agent_steps(job_id, seq, agent, skill, output, duration_ms) VALUES (:j, 1, 'Planner', 'S-search-poi', CAST(:o AS jsonb), 45)"),
        {"j": job_id, "o": json.dumps({"candidates": len(rows)})},
    )

    # Step 2: S-score-poi
    wanted = set(body.interests)
    scored = []
    for r in rows:
        tags = set(r["tags"] or [])
        overlap = len(wanted & tags)
        score = float(r["popularity"] or 10) + overlap * 25 + (15 if body.children_ages and (r["family_score"] or 0) >= 70 else 0)
        scored.append((score, dict(r)))
    scored.sort(key=lambda x: x[0], reverse=True)

    db.execute(
        text("INSERT INTO agent_steps(job_id, seq, agent, skill, output, duration_ms) VALUES (:j, 2, 'Planner', 'S-score-poi', CAST(:o AS jsonb), 30)"),
        {"j": job_id, "o": json.dumps({"top": [s[1]["slug"] for s in scored[:5]]})},
    )

    # Step 3 & 4: S-route-optimize + S-schedule-day
    per_day = 3 if body.pace == "relaxed" else (5 if body.pace == "busy" else 4)
    pool = [s[1] for s in scored]
    days_out = []
    used: set[str] = set()
    slots = ["08:30", "11:00", "14:00", "17:00", "19:30"]

    for d_idx in range(num_days):
        cur_date = body.start_date + timedelta(days=d_idx)
        day_items = []
        prev_lat, prev_lng = 16.0544, 108.2200
        for s_idx in range(per_day):
            pick = next((p for p in pool if p["slug"] not in used), None)
            if pick is None:
                break
            used.add(pick["slug"])
            dist = _haversine_km(prev_lat, prev_lng, float(pick["lat"]), float(pick["lng"]))
            travel_min = max(5, round(dist / 28.0 * 60))
            prev_lat, prev_lng = float(pick["lat"]), float(pick["lng"])
            day_items.append({
                "id": f"{d_idx}-{s_idx}-{pick['slug']}",
                "poiId": pick["slug"],
                "start": slots[s_idx % len(slots)],
                "durationMin": int(pick["avg_duration_min"] or 60),
                "travelMin": travel_min,
                "cost": int(pick["est_cost"] or 0) * max(1, body.adults),
                "reason": f"Phù hợp sở thích {', '.join(list(wanted & set(pick['tags'] or [])) or ['khám phá'])}",
                "isLocked": False,
                "booked": False,
            })
        days_out.append({
            "date": cur_date.isoformat(),
            "theme": f"Ngày {d_idx + 1} · Khám phá Đà Nẵng",
            "items": day_items,
            "rainy": False,
        })

    db.execute(
        text("INSERT INTO agent_steps(job_id, seq, agent, skill, output, duration_ms) VALUES (:j, 3, 'Planner', 'S-schedule-day', CAST(:o AS jsonb), 60)"),
        {"j": job_id, "o": json.dumps({"days": len(days_out)})},
    )

    snapshot = {
        "id": key,
        "title": body.title or f"Đà Nẵng {num_days} ngày",
        "budget": body.budget_total,
        "adults": body.adults,
        "children": len(body.children_ages),
        "stroller": body.stroller,
        "days": days_out,
        "expenses": [],
        "proposals": [],
    }

    db.execute(
        text("""
            INSERT INTO trips(id, user_id, destination_id, title, start_date, end_date, budget_total, adults, children, mobility_limited, status, client_itinerary)
            SELECT :id, :uid, d.id, :title, :sd, :ed, :b, :ad, CAST(:ch AS jsonb), :st, 'planned', CAST(:snap AS jsonb)
            FROM destinations d WHERE d.code='danang'
            ON CONFLICT (id) DO UPDATE SET
              title=EXCLUDED.title, start_date=EXCLUDED.start_date, end_date=EXCLUDED.end_date,
              budget_total=EXCLUDED.budget_total, client_itinerary=EXCLUDED.client_itinerary, deleted_at=NULL
        """),
        {
            "id": tid,
            "uid": user.id,
            "title": snapshot["title"],
            "sd": body.start_date,
            "ed": body.end_date,
            "b": body.budget_total,
            "ad": body.adults,
            "ch": json.dumps([{}] * len(body.children_ages)),
            "st": body.stroller,
            "snap": json.dumps(snapshot, ensure_ascii=False),
        },
    )

    db.execute(
        text("UPDATE agent_jobs SET status='succeeded', ended_at=now(), output=CAST(:o AS jsonb) WHERE id=:j"),
        {"j": job_id, "o": json.dumps({"trip_key": key})},
    )
    db.commit()
    return {"job_id": str(job_id), "itinerary": snapshot}


@router.get("/jobs/{job_id}")
def get_job(job_id: str, db: Db, user: Account):
    row = db.execute(
        text("SELECT id, kind, status, output, error, created_at FROM agent_jobs WHERE id=:id AND user_id=:u"),
        {"id": uuid.UUID(job_id), "u": user.id},
    ).mappings().first()
    if row is None:
        raise AppError("not_found", "Job not found", 404)
    steps = [
        dict(s)
        for s in db.execute(
            text("SELECT seq, agent, skill, output, duration_ms, ok FROM agent_steps WHERE job_id=:j ORDER BY seq"),
            {"j": uuid.UUID(job_id)},
        ).mappings()
    ]
    return {**dict(row), "id": str(row["id"]), "created_at": row["created_at"].isoformat(), "steps": steps}


@router.get("/jobs/{job_id}/events")
async def job_events(job_id: str, db: Db, user: Account):
    data = get_job(job_id, db, user)

    async def stream():
        for step in data["steps"]:
            yield f"data: {json.dumps({'type': 'step', **step})}\n\n"
            await asyncio.sleep(0.05)
        yield f"data: {json.dumps({'type': 'done', 'status': data['status']})}\n\n"

    return StreamingResponse(stream(), media_type="text/event-stream")


# ---- 3. AI Edit Alternatives (F03) -------------------------------------------
class AiEditIn(BaseModel):
    instruction: str = Field(min_length=2, max_length=500)
    exclude_slugs: list[str] = Field(default_factory=list)


@router.post("/itineraries/{key}:ai-edit")
def ai_edit(key: str, body: AiEditIn, db: Db, user: Account):
    ins = body.instruction.lower()
    conds = ["true"]
    if any(w in ins for w in ("trong nhà", "mưa", "indoor", "rain")):
        conds.append("NOT p.is_outdoor")
    if any(w in ins for w in ("rẻ", "tiết kiệm", "cheap", "budget")):
        conds.append("p.price_level <= 2")
    if any(w in ins for w in ("gia đình", "bé", "family", "kid")):
        conds.append("p.family_score >= 70")
    if any(w in ins for w in ("xe đẩy", "stroller", "ít đi bộ", "wheelchair")):
        conds.append("p.accessibility_score >= 70")

    rows = db.execute(
        text(f"""
            SELECT p.slug, p.name, p.name_en, p.type, p.area_code, p.price_level, p.is_outdoor,
                   COALESCE((SELECT min(amount) FROM poi_prices pp WHERE pp.poi_id=p.id), p.price_level * 80000) AS est_cost
            FROM agent.pois p
            WHERE {' AND '.join(conds)} AND NOT (p.slug = ANY(CAST(:ex AS text[])))
            ORDER BY p.popularity DESC LIMIT 4
        """),
        {"ex": body.exclude_slugs},
    ).mappings().all()
    return {"instruction": body.instruction, "alternatives": [dict(r) for r in rows]}


# ---- 4. Weather Context & Adaptation Proposals (F07) -------------------------
@router.get("/trips/{key}/context")
async def trip_context(key: str, db: Db, user: Account):
    tid = trip_id(user, key)
    row = db.execute(text("SELECT start_date, end_date FROM trips WHERE id=:id AND user_id=:u AND deleted_at IS NULL"), {"id": tid, "u": user.id}).mappings().first()
    if row is None:
        raise AppError("trip_not_found", "Trip not found", 404)

    ow_key = os.environ.get("OPENWEATHER_API_KEY", "").strip()
    forecast: list[dict[str, Any]] = []
    if ow_key:
        try:
            async with httpx.AsyncClient(timeout=6) as client:
                r = await client.get(
                    "https://api.openweathermap.org/data/2.5/forecast",
                    params={"lat": 16.0544, "lon": 108.2200, "appid": ow_key, "units": "metric"},
                )
                if r.status_code == 200:
                    seen: set[str] = set()
                    for item in r.json().get("list", []):
                        d_str = item["dt_txt"][:10]
                        if d_str not in seen:
                            seen.add(d_str)
                            weather_main = (item.get("weather") or [{}])[0].get("main", "Clear")
                            forecast.append({
                                "date": d_str,
                                "temp_c": round(item["main"]["temp"]),
                                "rainy": weather_main in ("Rain", "Thunderstorm", "Drizzle"),
                                "condition": weather_main,
                            })
        except Exception:
            pass

    if not forecast:
        cur = row["start_date"]
        while cur <= row["end_date"]:
            forecast.append({"date": cur.isoformat(), "temp_c": 29, "rainy": False, "condition": "Clear"})
            cur += timedelta(days=1)
    return {"trip_key": key, "forecast": forecast}


@router.get("/trips/{key}/proposals")
def list_proposals(key: str, db: Db, user: Account):
    tid = trip_id(user, key)
    rows = db.execute(
        text("SELECT id, trigger, summary, changes, status, created_at FROM adaptation_proposals WHERE trip_id=:t ORDER BY created_at DESC"),
        {"t": tid},
    ).mappings()
    return [{**dict(r), "id": str(r["id"]), "created_at": r["created_at"].isoformat()} for r in rows]


@router.post("/proposals/{pid}:accept")
def accept_proposal(pid: str, db: Db, user: Account):
    db.execute(text("UPDATE adaptation_proposals SET status='accepted', resolved_at=now() WHERE id=:id"), {"id": uuid.UUID(pid)})
    db.commit()
    return {"id": pid, "status": "accepted"}


@router.post("/proposals/{pid}:reject")
def reject_proposal(pid: str, db: Db, user: Account):
    db.execute(text("UPDATE adaptation_proposals SET status='rejected', resolved_at=now() WHERE id=:id"), {"id": uuid.UUID(pid)})
    db.commit()
    return {"id": pid, "status": "rejected"}


# ---- 5. Routes & Trip Map GeoJSON (F04) --------------------------------------
@router.get("/routes")
async def get_route(
    from_lat: float = Query(..., ge=-90, le=90),
    from_lng: float = Query(..., ge=-180, le=180),
    to_lat: float = Query(..., ge=-90, le=90),
    to_lng: float = Query(..., ge=-180, le=180),
    mode: Literal["driving", "walking"] = "driving",
):
    dist_km = _haversine_km(from_lat, from_lng, to_lat, to_lng)
    speed = 5.0 if mode == "walking" else 28.0
    duration_min = max(3, round(dist_km / speed * 60))
    coords = [[from_lng, from_lat], [to_lng, to_lat]]
    try:
        profile = "foot" if mode == "walking" else "driving"
        async with httpx.AsyncClient(timeout=4) as client:
            r = await client.get(f"https://router.project-osrm.org/route/v1/{profile}/{from_lng},{from_lat};{to_lng},{to_lat}?overview=simplified&geometries=geojson")
            if r.status_code == 200 and r.json().get("routes"):
                rt = r.json()["routes"][0]
                dist_km = round(rt["distance"] / 1000.0, 2)
                duration_min = max(1, round(rt["duration"] / 60.0))
                coords = rt["geometry"]["coordinates"]
    except Exception:
        pass
    return {"distance_km": round(dist_km, 2), "duration_min": duration_min, "coordinates": coords}


@router.get("/trips/{key}/map")
def get_trip_map(key: str, db: Db, user: Account, day: int = 0):
    tid = trip_id(user, key)
    snap = db.execute(text("SELECT client_itinerary FROM trips WHERE id=:id AND user_id=:u AND deleted_at IS NULL"), {"id": tid, "u": user.id}).scalar()
    if snap is None:
        raise AppError("trip_not_found", "Trip not found", 404)
    days = snap.get("days") or []
    if day < 0 or day >= len(days):
        return {"type": "FeatureCollection", "features": []}
    slugs = [it.get("poiId") for it in days[day].get("items", []) if it.get("poiId")]
    if not slugs:
        return {"type": "FeatureCollection", "features": []}
    pts = {
        r["slug"]: (float(r["lng"]), float(r["lat"]), r["name"])
        for r in db.execute(text("SELECT slug, lng, lat, name FROM agent.pois WHERE slug = ANY(CAST(:s AS text[]))"), {"s": slugs}).mappings()
    }
    coords = [[pts[s][0], pts[s][1]] for s in slugs if s in pts]
    features = [
        {"type": "Feature", "geometry": {"type": "Point", "coordinates": [pts[s][0], pts[s][1]]}, "properties": {"slug": s, "name": pts[s][2], "order": idx + 1}}
        for idx, s in enumerate(slugs)
        if s in pts
    ]
    if len(coords) >= 2:
        features.append({"type": "Feature", "geometry": {"type": "LineString", "coordinates": coords}, "properties": {"day": day}})
    return {"type": "FeatureCollection", "features": features}
