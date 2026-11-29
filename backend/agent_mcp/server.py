"""MCP server cho AI agent DanangTrip: truy cập DB CHỈ ĐỌC qua role `agent_ro` + schema `agent`.

Lớp bảo vệ (nhiều tầng): role chỉ SELECT view trong schema `agent` · transaction read-only · statement_timeout ·
chỉ nhận 1 câu SELECT/WITH · bọc LIMIT · cắt văn bản dài. Không có tool ghi.
"""
import datetime as dt
import decimal
import math
import os
import re
import uuid
from pathlib import Path
from typing import Any

from dotenv import load_dotenv

import psycopg
from psycopg.rows import dict_row
from mcp.server.fastmcp import FastMCP
from mcp.types import ToolAnnotations
from typing_extensions import NotRequired, TypedDict

load_dotenv(Path(__file__).resolve().parents[2] / ".env")

DSN = os.environ.get("AGENT_DATABASE_URL", "postgresql://agent_ro:agent_ro_dev@localhost:5433/danangtrip")
MAX_ROWS = 200
MAX_CELL_CHARS = 1500
TZ = dt.timezone(dt.timedelta(hours=7))  # Asia/Ho_Chi_Minh

# Khai báo quyền chỉ đọc cho các MCP client.
READ_ONLY = ToolAnnotations(readOnlyHint=True, destructiveHint=False, idempotentHint=True, openWorldHint=False)

mcp = FastMCP("danangtrip-db", instructions="Dữ liệu du lịch Đà Nẵng (chỉ đọc). Bắt đầu bằng db_schema nếu cần biết cột.")


# ---------- hạ tầng ----------
def _jsonable(v: Any) -> Any:
    if isinstance(v, decimal.Decimal):
        return float(v) if v != v.to_integral_value() else int(v)
    if isinstance(v, (dt.datetime, dt.date, dt.time)):
        return v.isoformat()
    if isinstance(v, uuid.UUID):
        return str(v)
    if isinstance(v, str) and len(v) > MAX_CELL_CHARS:
        return v[:MAX_CELL_CHARS] + "…[cắt bớt]"
    if isinstance(v, (list, tuple)):
        return [_jsonable(x) for x in v]
    if isinstance(v, dict):
        return {k: _jsonable(x) for k, x in v.items()}
    return v


def _run(sql: str, params: Any = None, limit: int = 50) -> dict:
    limit = max(1, min(int(limit), MAX_ROWS))
    wrapped = f"SELECT * FROM ({sql}) AS q LIMIT {limit + 1}"
    try:
        with psycopg.connect(DSN, row_factory=dict_row, connect_timeout=5) as conn:
            conn.read_only = True
            rows = conn.execute(wrapped, params).fetchall()
    except psycopg.Error as e:
        return {"error": (e.diag.message_primary or str(e)).strip()}
    truncated = len(rows) > limit
    rows = [{k: _jsonable(v) for k, v in r.items()} for r in rows[:limit]]
    return {"row_count": len(rows), "truncated": truncated, "rows": rows}


_FORBIDDEN = re.compile(r"\b(insert|update|delete|drop|alter|create|grant|revoke|truncate|copy|call|do|set|reset|pg_sleep|pg_read_\w+|lo_\w+)\b", re.I)


def _check_select(sql: str) -> str | None:
    s = sql.strip().rstrip(";").strip()
    if not s:
        return "SQL rỗng"
    if ";" in s:
        return "Chỉ cho phép MỘT câu lệnh (không dùng dấu ;)"
    if not re.match(r"(?is)^(select|with)\b", s):
        return "Chỉ cho phép SELECT/WITH"
    if _FORBIDDEN.search(re.sub(r"'[^']*'", "''", s)):
        return "Câu lệnh chứa từ khoá không được phép (chỉ đọc)"
    return None


# ---------- tool: khám phá & SQL tự do ----------
@mcp.tool(annotations=READ_ONLY)
def db_schema(view: str | None = None) -> dict:
    """Liệt kê các view dữ liệu (schema `agent`) kèm cột/kiểu. Truyền `view` (vd. "pois") để xem một view."""
    sql = """SELECT c.relname AS view, obj_description(c.oid) AS description,
                    a.attname AS column, format_type(a.atttypid, a.atttypmod) AS type
             FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace AND n.nspname = 'agent'
             JOIN pg_attribute a ON a.attrelid = c.oid AND a.attnum > 0 AND NOT a.attisdropped
             WHERE c.relkind = 'v' AND (%(v)s::text IS NULL OR c.relname = %(v)s::text)
             ORDER BY c.relname, a.attnum"""
    r = _run(sql, {"v": view}, MAX_ROWS)
    if "error" in r:
        return r
    out: dict[str, dict] = {}
    for row in r["rows"]:
        v = out.setdefault(row["view"], {"description": row["description"], "columns": {}})
        v["columns"][row["column"]] = row["type"]
    return {"views": out}


@mcp.tool(annotations=READ_ONLY)
def db_query(sql: str, limit: int = 50) -> dict:
    """Chạy MỘT câu SELECT/WITH (PostgreSQL + PostGIS) trên schema `agent`. Tối đa 200 dòng, timeout 5s.
    Ví dụ: SELECT slug, name, rating_avg FROM pois WHERE type='cafe' ORDER BY rating_avg DESC. Lỗi → đọc `error` rồi sửa SQL."""
    if (err := _check_select(sql)):
        return {"error": err}
    return _run(sql.strip().rstrip(";"), None, limit)


# ---------- tool: tiện ích có kiểu ----------
@mcp.tool(annotations=READ_ONLY)
def search_pois(
    q: str | None = None,
    type: str | None = None,
    area: str | None = None,
    tags: list[str] | None = None,
    max_price_level: int | None = None,
    outdoor: bool | None = None,
    min_family_score: int | None = None,
    near_lat: float | None = None,
    near_lng: float | None = None,
    radius_m: int = 3000,
    open_weekday: int | None = None,
    open_at: str | None = None,
    limit: int = 10,
) -> dict:
    """Tìm POI. q: từ khoá tên/mô tả (không dấu cũng được). type: restaurant|cafe|hotel|attraction|activity|craft_village|
    spa|shopping|beach|temple|museum|market|other. area: mã khu vực (my_khe, son_tra, hai_chau, ngu_hanh_son, hoi_an, ba_na...).
    tags: có TẤT CẢ tag. near_*: lọc theo bán kính (m) và sắp theo khoảng cách. open_weekday (0=CN..6=T7) + open_at "HH:MM":
    chỉ POI đang mở lúc đó. Kết quả gọn; dùng get_poi để lấy đủ chi tiết."""
    where, p = ["TRUE"], {}
    if q:
        p["q"] = f"%{q}%"
        where.append("(unaccent(coalesce(name,'') || ' ' || coalesce(name_en,'') || ' ' || coalesce(description,'')) ILIKE unaccent(%(q)s))")
    if type:
        where.append("type = %(type)s"); p["type"] = type
    if area:
        where.append("area_code = %(area)s"); p["area"] = area
    if tags:
        where.append("tags @> %(tags)s::text[]"); p["tags"] = tags
    if max_price_level:
        where.append("price_level <= %(pl)s"); p["pl"] = max_price_level
    if outdoor is not None:
        where.append("is_outdoor = %(out)s"); p["out"] = outdoor
    if min_family_score:
        where.append("family_score >= %(fs)s"); p["fs"] = min_family_score
    order = "popularity DESC, rating_avg DESC NULLS LAST"
    dist = "NULL::int AS distance_m"
    if near_lat is not None and near_lng is not None:
        p.update(lat=near_lat, lng=near_lng, rad=radius_m)
        d = "ST_Distance(ST_SetSRID(ST_MakePoint(lng,lat),4326)::geography, ST_SetSRID(ST_MakePoint(%(lng)s,%(lat)s),4326)::geography)"
        dist = f"round({d})::int AS distance_m"
        where.append(f"{d} <= %(rad)s")
        order = "distance_m"
    if open_weekday is not None and open_at:
        p.update(wd=open_weekday, t=open_at)
        where.append("""id IN (SELECT poi_id FROM poi_hours WHERE weekday = %(wd)s AND NOT is_closed AND
                         (open_time <= %(t)s::time AND (close_time >= %(t)s::time OR close_time <= open_time)))""")
    sql = f"""SELECT * FROM (SELECT slug, name, type, area_code, price_level, rating_avg, avg_duration_min, is_outdoor,
                family_score, lat, lng, tags, popularity, {dist} FROM pois WHERE {' AND '.join(where)}) s ORDER BY {order}"""
    return _run(sql, p, min(limit, 50))


@mcp.tool(annotations=READ_ONLY)
def get_poi(poi: str) -> dict:
    """Chi tiết đầy đủ một POI theo `slug` (hoặc id): mô tả, câu chuyện, mẹo, giờ mở cửa, giá, tiện ích."""
    key = {"k": poi}
    base = _run("SELECT * FROM pois WHERE slug = %(k)s OR id::text = %(k)s", key, 1)
    if "error" in base or not base["rows"]:
        return base if "error" in base else {"error": f"Không tìm thấy POI '{poi}'"}
    p = base["rows"][0]
    hours = _run("SELECT weekday, open_time, close_time, is_closed, note FROM poi_hours WHERE poi_id = %(i)s::uuid ORDER BY weekday", {"i": p["id"]}, 20)
    exc = _run("SELECT date, open_time, close_time, is_closed, note FROM poi_hour_exceptions WHERE poi_id = %(i)s::uuid AND date >= current_date ORDER BY date", {"i": p["id"]}, 20)
    prices = _run("SELECT name, kind, amount, unit, pricing_model, child_amount FROM poi_prices WHERE poi_id = %(i)s::uuid ORDER BY kind, amount", {"i": p["id"]}, 50)
    return {"poi": p, "hours": hours.get("rows", []), "hour_exceptions": exc.get("rows", []), "prices": prices.get("rows", [])}


@mcp.tool(annotations=READ_ONLY)
def get_events(date_from: str, date_to: str, area_lat: float | None = None, area_lng: float | None = None, radius_m: int = 10000) -> dict:
    """Sự kiện diễn ra trong khoảng [date_from, date_to] (YYYY-MM-DD, giờ VN). Đã mở rộng sự kiện lặp (RRULE) thành các lần cụ thể."""
    try:
        d0 = dt.datetime.fromisoformat(date_from).replace(tzinfo=TZ)
        d1 = dt.datetime.fromisoformat(date_to).replace(tzinfo=TZ) + dt.timedelta(days=1)
    except ValueError:
        return {"error": "date_from/date_to phải dạng YYYY-MM-DD"}
    if d1 - d0 > dt.timedelta(days=60):
        return {"error": "Khoảng ngày tối đa 60 ngày"}
    r = _run("SELECT * FROM events", None, MAX_ROWS)
    if "error" in r:
        return r
    from dateutil.rrule import rrulestr
    out = []
    for e in r["rows"]:
        if area_lat is not None and area_lng is not None and e["lat"] is not None:
            if _haversine_m(area_lat, area_lng, e["lat"], e["lng"]) > radius_m:
                continue
        start = dt.datetime.fromisoformat(e["start_at"]).astimezone(TZ)
        end = dt.datetime.fromisoformat(e["end_at"]).astimezone(TZ) if e["end_at"] else None
        dur = (end - start) if end else dt.timedelta(0)
        if e["rrule"]:
            try:
                occ = rrulestr(e["rrule"], dtstart=start).between(d0 - dur, d1, inc=True)
            except Exception:
                continue
            if end and e["rrule"] and "UNTIL" not in e["rrule"].upper() and "COUNT" not in e["rrule"].upper():
                dur = dt.timedelta(0)
        else:
            occ = [start] if (start < d1 and (end or start) >= d0) else []
        for o in occ[:31]:
            out.append({
                "title": e["title"], "category": e["category"], "poi_slug": e["poi_slug"], "lat": e["lat"], "lng": e["lng"],
                "date": o.date().isoformat(), "from": e["time_of_day_start"], "to": e["time_of_day_end"],
                "description": e["description"], "impact": e["impact"],
            })
    out.sort(key=lambda x: (x["date"], x["from"] or ""))
    return {"row_count": len(out), "rows": out}


@mcp.tool(annotations=READ_ONLY)
def search_knowledge(query: str, lang: str = "vi", kind: str | None = None, poi: str | None = None, limit: int = 5) -> dict:
    """Tìm đoạn tri thức văn hoá/lịch sử/ẩm thực/ứng xử/thực dụng để TRẢ LỜI CÓ TRÍCH DẪN. kind: history|culture|food|festival|
    etiquette|practical. poi: slug để giới hạn theo địa điểm. Kết quả xếp theo số từ khoá khớp; có title/source_url để trích nguồn."""
    words = [w for w in re.split(r"\W+", query) if len(w) >= 2][:8]
    if not words:
        return {"error": "query rỗng"}
    p: dict[str, Any] = {"lang": lang, "kind": kind, "poi": poi}
    score = " + ".join(f"(unaccent(content || ' ' || title) ILIKE unaccent(%(w{i})s))::int" for i in range(len(words)))
    for i, w in enumerate(words):
        p[f"w{i}"] = f"%{w}%"
    sql = f"""SELECT * FROM (SELECT title, kind, lang, poi_slug, source_url, content, ({score}) AS score FROM knowledge
              WHERE lang = %(lang)s AND (%(kind)s::text IS NULL OR kind = %(kind)s) AND (%(poi)s::text IS NULL OR poi_slug = %(poi)s)) s
              WHERE score > 0 ORDER BY score DESC, title"""
    return _run(sql, p, min(limit, 10))


def _haversine_m(lat1, lng1, lat2, lng2) -> float:
    r = 6371000
    a = math.sin(math.radians(lat2 - lat1) / 2) ** 2 + math.cos(math.radians(lat1)) * math.cos(math.radians(lat2)) * math.sin(math.radians(lng2 - lng1) / 2) ** 2
    return 2 * r * math.asin(math.sqrt(a))


class TravelPoint(TypedDict):
    lat: float
    lng: float
    name: NotRequired[str | None]


@mcp.tool(annotations=READ_ONLY)
def estimate_travel(points: list[TravelPoint], mode: str = "motorbike") -> dict:
    """ƯỚC LƯỢNG (không phải chỉ đường thật) quãng đường/thời gian di chuyển lần lượt giữa các điểm.
    points: [{"name": "...", "lat": 16.06, "lng": 108.22}, ...]. mode: walk|motorbike|car. Dùng đường chim bay × 1.3, tốc độ đô thị."""
    speed = {"walk": 4.5, "motorbike": 25.0, "car": 22.0}.get(mode)
    if speed is None:
        return {"error": "mode phải là walk|motorbike|car"}
    if not 2 <= len(points) <= 30:
        return {"error": "Cần 2–30 điểm"}
    legs, total_m = [], 0
    for a, b in zip(points, points[1:]):
        m = round(_haversine_m(a["lat"], a["lng"], b["lat"], b["lng"]) * 1.3)
        total_m += m
        legs.append({"from": a.get("name"), "to": b.get("name"), "distance_m": m, "minutes": max(1, round(m / 1000 / speed * 60))})
    return {"mode": mode, "estimate": True, "legs": legs, "total_distance_m": total_m, "total_minutes": sum(l["minutes"] for l in legs)}
