# Mẫu SQL (đã chạy được trên schema `agent`)

```sql
-- Thống kê số POI theo loại
SELECT type, count(*) AS n FROM pois GROUP BY type ORDER BY n DESC;

-- Top địa điểm hợp gia đình, ít đi bộ
SELECT slug, name, area_code, family_score, walking_intensity FROM pois
WHERE family_score >= 70 AND walking_intensity <= 2 ORDER BY family_score DESC, popularity DESC LIMIT 10;

-- Quán/điểm đang mở lúc 21:00 thứ Hai (weekday=1), qua nửa đêm xử lý bằng close<=open
SELECT p.slug, p.name FROM pois p JOIN poi_hours h ON h.poi_id = p.id
WHERE h.weekday = 1 AND NOT h.is_closed
  AND h.open_time <= TIME '21:00' AND (h.close_time >= TIME '21:00' OR h.close_time <= h.open_time);

-- Giá vé người lớn/trẻ em của một điểm
SELECT name, amount, child_amount, pricing_model FROM poi_prices WHERE poi_slug = 'ngu-hanh-son' AND kind = 'ticket';

-- Địa điểm trong bán kính 2 km quanh Cầu Rồng, gần nhất trước
SELECT slug, name, type, round(ST_Distance(ST_SetSRID(ST_MakePoint(lng,lat),4326)::geography,
       ST_SetSRID(ST_MakePoint(108.2276,16.0610),4326)::geography)) AS m
FROM pois WHERE ST_DWithin(ST_SetSRID(ST_MakePoint(lng,lat),4326)::geography,
       ST_SetSRID(ST_MakePoint(108.2276,16.0610),4326)::geography, 2000) ORDER BY m;

-- Ngân sách ăn uống: trung bình giá món theo quán
SELECT poi_slug, round(avg(amount)) AS avg_vnd FROM poi_prices WHERE kind = 'menu' GROUP BY poi_slug ORDER BY avg_vnd;

-- Tri thức ứng xử của một địa điểm
SELECT title, content, source_url FROM knowledge WHERE poi_slug = 'chua-linh-ung-son-tra' AND kind = 'etiquette' AND lang = 'vi';

-- POI có tag nhưng thiếu giờ mở cửa (kiểm chất lượng dữ liệu)
SELECT p.slug FROM pois p WHERE NOT EXISTS (SELECT 1 FROM poi_hours h WHERE h.poi_id = p.id);
```
