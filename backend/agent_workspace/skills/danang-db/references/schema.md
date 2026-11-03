# Schema `agent` (chỉ đọc)

Gọi `db_schema` để lấy danh sách cột mới nhất. Tóm tắt:

| View | Nội dung | Khoá/ghi chú |
|---|---|---|
| `pois` | địa điểm đã duyệt | `slug` (duy nhất), `id`; `name` (vi), `name_en`; `lat`,`lng`; `tags`,`amenities` là mảng text |
| `poi_hours` | giờ mở cửa theo thứ | `poi_slug`,`weekday` 0=CN..6=T7,`open_time`,`close_time`,`is_closed` |
| `poi_hour_exceptions` | ngày đặc biệt | `poi_slug`,`date`,`is_closed` |
| `poi_prices` | giá menu/vé/dịch vụ (VND) | `kind` menu\|ticket\|service; `pricing_model`; `child_amount` |
| `tags` | danh mục tag | `code`,`kind`,`name_vi`,`name_en` |
| `events` | sự kiện đã xuất bản | `rrule` nếu lặp; `time_of_day_start/end`; `impact` jsonb |
| `knowledge` | đoạn tri thức (RAG) | `kind`,`title`,`lang`,`content`,`source_url`,`poi_slug` |
| `weather` | dự báo theo giờ (cache) | `cell_id`,`hour_ts`,`temp`,`pop` (xác suất mưa 0..1),`rain_mm`; có thể rỗng |

## Giá trị hợp lệ
- `pois.type`: restaurant, cafe, hotel, attraction, activity, craft_village, spa, shopping, beach, temple, museum, market, other
- `pois.area_code`: son_tra, my_khe, hai_chau, ngu_hanh_son, hoi_an, ba_na, …
- `pois.price_level`: 1 (rẻ) … 4 (đắt); `walking_intensity`: 1 (nhẹ) … 5 (rất mệt)
- `pois.family_score`, `accessibility_score`: 0–100
- `tags.kind`: interest, cuisine, culture, vibe, audience
- Tag hiện có: food, seafood, beach, culture, history, nature, nightlife, shopping, relax, craft, photo, entertainment, adventure, mi_quang, banh_xeo, street_food, coffee, sunset, scenic, local, kid_friendly, senior_friendly
- `knowledge.kind`: history, culture, food, festival, etiquette, practical; `lang`: vi, en, …

## Mẹo PostGIS
- Khoảng cách (m) giữa POI và điểm: `ST_Distance(ST_SetSRID(ST_MakePoint(lng,lat),4326)::geography, ST_SetSRID(ST_MakePoint(108.2271,16.0614),4326)::geography)`
- Tìm không dấu: `unaccent(name) ILIKE unaccent('%ca phe%')`
- Mảng tag chứa: `tags @> ARRAY['kid_friendly','beach']`; chứa bất kỳ: `tags && ARRAY['coffee','sunset']`
