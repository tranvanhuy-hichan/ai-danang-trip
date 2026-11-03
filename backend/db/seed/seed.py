"""Nạp dữ liệu seed (idempotent: chạy nhiều lần không trùng).

    DATABASE_URL=postgresql+psycopg://... python db/seed/seed.py
"""
import json
import os
import sys
from pathlib import Path

import psycopg

sys.path.insert(0, str(Path(__file__).parent))
import data  # noqa: E402

DEFAULT_URL = "postgresql://danangtrip:danangtrip@localhost:5433/danangtrip"
QUALITY = {"data_quality": "seed_unverified"}


def dsn() -> str:
    return os.environ.get("DATABASE_URL", DEFAULT_URL).replace("postgresql+psycopg://", "postgresql://")


def seed_reference(cur) -> str:
    for i, (code, native, en) in enumerate(data.LANGUAGES):
        cur.execute(
            """INSERT INTO languages(code, name_native, name_en, sort) VALUES (%s,%s,%s,%s)
               ON CONFLICT (code) DO UPDATE SET name_native=EXCLUDED.name_native, name_en=EXCLUDED.name_en""",
            (code, native, en, i),
        )

    d = data.DESTINATION
    lat, lng = d["center"]
    min_lng, min_lat, max_lng, max_lat = d["bbox"]
    cur.execute(
        """INSERT INTO destinations(code, name, center, bbox)
           VALUES (%s, %s, ST_SetSRID(ST_MakePoint(%s,%s),4326)::geography, ST_MakeEnvelope(%s,%s,%s,%s,4326))
           ON CONFLICT (code) DO UPDATE SET name=EXCLUDED.name
           RETURNING id""",
        (d["code"], d["name"], lng, lat, min_lng, min_lat, max_lng, max_lat),
    )
    dest_id = cur.fetchone()[0]

    for code, kind, vi, en in data.TAGS:
        cur.execute(
            """INSERT INTO tags(code, kind, name_i18n) VALUES (%s,%s,%s)
               ON CONFLICT (code) DO UPDATE SET name_i18n=EXCLUDED.name_i18n""",
            (code, kind, json.dumps({"vi": vi, "en": en}, ensure_ascii=False)),
        )
    return dest_id


def seed_pois(cur, dest_id) -> dict:
    cur.execute("SELECT code, id FROM tags")
    tag_ids = dict(cur.fetchall())
    poi_ids = {}

    for p in data.POIS:
        lat, lng = p["ll"]
        cur.execute(
            """INSERT INTO pois(destination_id, type, slug, location, area_code, price_level, avg_duration_min,
                                is_outdoor, indoor_alt_ok, family_score, accessibility_score, walking_intensity,
                                bookable, status, source, popularity, attributes)
               VALUES (%s,%s,%s, ST_SetSRID(ST_MakePoint(%s,%s),4326)::geography, %s,%s,%s,
                       %s,%s,%s,%s,%s, %s,'approved','import',%s,%s)
               ON CONFLICT (slug) DO UPDATE SET price_level=EXCLUDED.price_level, avg_duration_min=EXCLUDED.avg_duration_min,
                   family_score=EXCLUDED.family_score, accessibility_score=EXCLUDED.accessibility_score,
                   walking_intensity=EXCLUDED.walking_intensity, bookable=EXCLUDED.bookable, status='approved'
               RETURNING id""",
            (dest_id, p["type"], p["slug"], lng, lat, p["area"], p["price"], p["dur"],
             p["outdoor"], not p["outdoor"], p["family"], p["access"], p["walk"],
             p["bookable"], max(p["family"], 50) / 10.0, json.dumps(QUALITY)),
        )
        pid = cur.fetchone()[0]
        poi_ids[p["slug"]] = pid

        for lang, name, desc in (("vi", p["vi"], p["dvi"]), ("en", p["en"], p["den"])):
            cur.execute(
                """INSERT INTO poi_translations(poi_id, lang, name, description) VALUES (%s,%s,%s,%s)
                   ON CONFLICT (poi_id, lang) DO UPDATE SET name=EXCLUDED.name, description=EXCLUDED.description""",
                (pid, lang, name, desc),
            )

        # Giờ mở cửa: thay toàn bộ để idempotent
        cur.execute("DELETE FROM poi_hours WHERE poi_id=%s", (pid,))
        open_t, close_t = p["hours"]
        for weekday in range(7):
            cur.execute(
                "INSERT INTO poi_hours(poi_id, weekday, open_time, close_time) VALUES (%s,%s,%s,%s)",
                (pid, weekday, open_t, close_t),
            )

        cur.execute("DELETE FROM poi_prices WHERE poi_id=%s", (pid,))
        for name, kind, amount, child, model in p["prices"]:
            cur.execute(
                """INSERT INTO poi_prices(poi_id, name, kind, amount, child_amount, pricing_model, source)
                   VALUES (%s,%s,%s,%s,%s,%s,'estimate')""",
                (pid, name, kind, amount, child or None, model),
            )

        cur.execute("DELETE FROM poi_tags WHERE poi_id=%s", (pid,))
        for code, weight in p["tags"]:
            cur.execute("INSERT INTO poi_tags(poi_id, tag_id, weight) VALUES (%s,%s,%s)", (pid, tag_ids[code], weight))

        for amen in p["amen"]:
            cur.execute(
                "INSERT INTO poi_amenities(poi_id, amenity_code) VALUES (%s,%s) ON CONFLICT DO NOTHING", (pid, amen)
            )

        cur.execute(
            """INSERT INTO feed_items(kind, ref_id) VALUES ('poi', %s) ON CONFLICT (kind, ref_id) DO NOTHING""", (pid,)
        )
    return poi_ids


def seed_events(cur, dest_id, poi_ids) -> None:
    for e in data.EVENTS:
        open_t, close_t = e["tod"]
        cur.execute(
            """INSERT INTO events(destination_id, poi_id, slug, title_i18n, description_i18n, category, location,
                                  start_at, rrule, time_of_day_start, time_of_day_end, source, impact)
               SELECT %s, %s, %s, %s, %s, %s, p.location, %s, %s, %s, %s, 'seed', %s
               FROM pois p WHERE p.id = %s
               ON CONFLICT (slug) DO UPDATE SET title_i18n=EXCLUDED.title_i18n, rrule=EXCLUDED.rrule""",
            (dest_id, poi_ids[e["poi"]], e["slug"],
             json.dumps(e["title"], ensure_ascii=False), json.dumps(e["desc"], ensure_ascii=False),
             e["category"], e["anchor"], e["rrule"], open_t, close_t, json.dumps(e["impact"]),
             poi_ids[e["poi"]]),
        )


def seed_knowledge(cur, dest_id, poi_ids) -> None:
    for key, (kind, poi_slug, langs) in data.KNOWLEDGE.items():
        for lang, (title, content) in langs.items():
            cur.execute(
                """INSERT INTO knowledge_docs(destination_id, poi_id, kind, slug, title, lang, status)
                   VALUES (%s,%s,%s,%s,%s,%s,'published')
                   ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title RETURNING id""",
                (dest_id, poi_ids.get(poi_slug), kind, f"{key}-{lang}", title, lang),
            )
            doc_id = cur.fetchone()[0]
            cur.execute(
                """INSERT INTO knowledge_chunks(doc_id, seq, lang, content) VALUES (%s,0,%s,%s)
                   ON CONFLICT (doc_id, seq) DO UPDATE SET content=EXCLUDED.content""",
                (doc_id, lang, content),
            )


def main() -> None:
    with psycopg.connect(dsn()) as conn, conn.cursor() as cur:
        dest_id = seed_reference(cur)
        poi_ids = seed_pois(cur, dest_id)
        seed_events(cur, dest_id, poi_ids)
        seed_knowledge(cur, dest_id, poi_ids)
        conn.commit()
    print(f"Seeded: {len(data.LANGUAGES)} languages, {len(data.TAGS)} tags, {len(data.POIS)} POIs, "
          f"{len(data.EVENTS)} events, {len(data.KNOWLEDGE)} knowledge topics")


if __name__ == "__main__":
    main()
