-- Schema `agent`: mặt cắt DỮ LIỆU CÔNG KHAI dành cho AI agent (chỉ đọc).
-- Agent KHÔNG thấy bảng gốc: không có users/tokens/thanh toán/đặt chỗ; POI chỉ lấy status='approved' chưa xoá.
-- Dữ liệu theo từng người dùng (chuyến đi, chi tiêu...) sẽ đi qua API backend có xác thực, không qua đây.

CREATE SCHEMA IF NOT EXISTS agent;

CREATE OR REPLACE VIEW agent.pois AS
SELECT p.id, p.slug, p.type, d.code AS destination,
       tv.name, tv.description, tv.story, tv.tips,
       te.name AS name_en, te.description AS description_en,
       p.address, p.ward, p.area_code, p.phone, p.website,
       ST_Y(p.location::geometry) AS lat, ST_X(p.location::geometry) AS lng,
       p.price_level, p.avg_duration_min, p.is_outdoor, p.indoor_alt_ok,
       p.rating_avg, p.rating_count, p.family_score, p.accessibility_score,
       p.walking_intensity, p.bookable, p.popularity, p.attributes,
       COALESCE((SELECT array_agg(t.code ORDER BY pt.weight DESC, t.code)
                 FROM poi_tags pt JOIN tags t ON t.id = pt.tag_id WHERE pt.poi_id = p.id), '{}') AS tags,
       COALESCE((SELECT array_agg(a.amenity_code ORDER BY a.amenity_code)
                 FROM poi_amenities a WHERE a.poi_id = p.id), '{}') AS amenities
FROM pois p
JOIN destinations d ON d.id = p.destination_id
LEFT JOIN poi_translations tv ON tv.poi_id = p.id AND tv.lang = 'vi'
LEFT JOIN poi_translations te ON te.poi_id = p.id AND te.lang = 'en'
WHERE p.status = 'approved' AND p.deleted_at IS NULL;

CREATE OR REPLACE VIEW agent.poi_hours AS
SELECT h.poi_id, p.slug AS poi_slug, h.weekday, h.open_time, h.close_time, h.is_closed, h.note
FROM poi_hours h JOIN agent.pois p ON p.id = h.poi_id;

CREATE OR REPLACE VIEW agent.poi_hour_exceptions AS
SELECT x.poi_id, p.slug AS poi_slug, x.date, x.open_time, x.close_time, x.is_closed, x.note
FROM poi_hour_exceptions x JOIN agent.pois p ON p.id = x.poi_id;

CREATE OR REPLACE VIEW agent.poi_prices AS
SELECT x.poi_id, p.slug AS poi_slug, x.name, x.kind, x.amount, x.unit, x.pricing_model,
       x.child_amount, x.source, x.valid_from, x.valid_to
FROM poi_prices x JOIN agent.pois p ON p.id = x.poi_id;

CREATE OR REPLACE VIEW agent.tags AS
SELECT code, kind, name_i18n->>'vi' AS name_vi, name_i18n->>'en' AS name_en FROM tags;

CREATE OR REPLACE VIEW agent.events AS
SELECT e.id, e.slug, e.poi_id, p.slug AS poi_slug,
       e.title_i18n->>'vi' AS title, e.title_i18n->>'en' AS title_en,
       e.description_i18n->>'vi' AS description, e.category,
       ST_Y(e.location::geometry) AS lat, ST_X(e.location::geometry) AS lng,
       e.start_at, e.end_at, e.rrule, e.time_of_day_start, e.time_of_day_end, e.impact
FROM events e LEFT JOIN pois p ON p.id = e.poi_id
WHERE e.status = 'published';

CREATE OR REPLACE VIEW agent.knowledge AS
SELECT c.id AS chunk_id, d.id AS doc_id, d.kind, d.title, d.lang, d.slug AS doc_slug,
       d.poi_id, p.slug AS poi_slug, d.source_url, c.seq, c.content, c.meta
FROM knowledge_chunks c
JOIN knowledge_docs d ON d.id = c.doc_id AND d.status = 'published'
LEFT JOIN pois p ON p.id = d.poi_id;

CREATE OR REPLACE VIEW agent.weather AS
SELECT cell_id, hour_ts, temp, feels_like, pop, rain_mm, wind, uv, condition FROM weather_cache;

COMMENT ON VIEW agent.pois IS 'Địa điểm (POI) đã duyệt; name=tiếng Việt, name_en=tiếng Anh; lat/lng độ; tags/amenities là mảng mã';
COMMENT ON VIEW agent.poi_hours IS 'Giờ mở cửa theo thứ: weekday 0=Chủ nhật..6=Thứ Bảy';
COMMENT ON VIEW agent.poi_prices IS 'Giá (VND, số nguyên): kind menu|ticket|service; pricing_model per_person|per_group|per_child_discount';
COMMENT ON VIEW agent.events IS 'Sự kiện đã xuất bản; rrule (RFC5545) nếu lặp; time_of_day_* là giờ trong ngày';
COMMENT ON VIEW agent.knowledge IS 'Đoạn tri thức văn hoá/lịch sử/ẩm thực/ứng xử đã xuất bản (RAG)';
COMMENT ON VIEW agent.tags IS 'Danh mục tag; kind interest|cuisine|culture|vibe|audience';
COMMENT ON VIEW agent.weather IS 'Dự báo theo giờ (cache); cell_id là ô lưới; pop = xác suất mưa 0..1';
