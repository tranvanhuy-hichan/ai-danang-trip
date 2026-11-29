"""Enrich the test catalog without overwriting reviewed or merchant data."""

from pathlib import Path

from dotenv import dotenv_values
import psycopg

from seed import dsn

ROOT = Path(__file__).resolve().parents[3]
DEMO_PLACES = [
    ("han-river-walk", "attraction", "hai_chau", 16.0720, 108.2250, True,
     "Dạo sông Hàn về đêm", "Han River Night Walk", ["nightlife", "photo", "relax"]),
    ("demo-son-tra-bay-walk", "activity", "son_tra", 16.0875, 108.2515, True,
     "Đi dạo ven vịnh Sơn Trà (mẫu)", "Son Tra Bay Walk (demo)", ["nature", "photo"]),
    ("demo-hai-chau-family-cafe", "cafe", "hai_chau", 16.0647, 108.2192, False,
     "Quán cà phê gia đình Hải Châu (mẫu)", "Hai Chau Family Cafe (demo)", ["food", "coffee"]),
    ("demo-my-khe-seafood", "restaurant", "my_khe", 16.0562, 108.2442, False,
     "Quán hải sản Mỹ Khê (mẫu)", "My Khe Seafood Restaurant (demo)", ["food"]),
    ("demo-ngu-hanh-son-craft", "craft_village", "ngu_hanh_son", 15.9975, 108.2635, False,
     "Xưởng thủ công Ngũ Hành Sơn (mẫu)", "Marble Mountains Craft Workshop (demo)", ["craft", "culture"]),
]


def seed_catalog(conn):
    for slug, kind, area, lat, lng, outdoor, vi, en, tags in DEMO_PLACES:
        poi_id = conn.execute("""
            INSERT INTO pois(destination_id, slug, type, area_code, location, status, source,
              price_level, avg_duration_min, is_outdoor, indoor_alt_ok, family_score,
              accessibility_score, walking_intensity, popularity, attributes)
            SELECT id, %s,%s,%s,ST_SetSRID(ST_MakePoint(%s,%s),4326)::geography,'approved','import',
              %s,60,%s,%s,80,75,2,5,'{"data_quality":"seed_unverified"}'::jsonb
            FROM destinations WHERE code='danang'
            ON CONFLICT (slug) DO NOTHING RETURNING id
        """, (slug, kind, area, lng, lat, 2 if kind in {"cafe", "restaurant"} else 1, outdoor, not outdoor)).fetchone()
        if poi_id is None:
            continue
        poi_id = poi_id[0]
        with conn.cursor() as cur:
            cur.executemany("""
                INSERT INTO poi_translations(poi_id,lang,name,description)
                VALUES (%s,%s,%s,%s)
            """, [(poi_id, "vi", vi, "Dữ liệu mẫu để kiểm thử tìm kiếm và lịch trình."),
                  (poi_id, "en", en, "Sample place data for testing search and itinerary flows.")])
            cur.executemany("INSERT INTO poi_hours(poi_id,weekday,open_time,close_time) VALUES (%s,%s,%s,%s)",
                            [(poi_id, day, "08:00", "22:00") for day in range(7)])
        conn.execute("""
            INSERT INTO poi_tags(poi_id,tag_id,weight)
            SELECT %s,id,5 FROM tags WHERE code=ANY(%s)
        """, (poi_id, tags))
        conn.execute("INSERT INTO poi_amenities(poi_id,amenity_code) VALUES (%s,'stroller_ok'),(%s,'wc')",
                     (poi_id, poi_id))
        conn.execute("""
            INSERT INTO poi_prices(poi_id,name,kind,amount,pricing_model,source)
            VALUES (%s,'Mức phí mẫu','service',%s,'per_person','estimate')
        """, (poi_id, 65000 if kind in {"cafe", "restaurant"} else 0))
        conn.execute("INSERT INTO feed_items(kind,ref_id) VALUES ('poi',%s)", (poi_id,))


if __name__ == "__main__":
    values = dotenv_values(ROOT / ".env")
    url = (values.get("DIRECT_URL") or dsn()).replace("postgresql+psycopg://", "postgresql://")
    with psycopg.connect(url, prepare_threshold=None) as conn:
        seed_catalog(conn)
        count = conn.execute("SELECT count(*) FROM agent.pois").fetchone()[0]
    print(f"Published POIs available for testing: {count}")
