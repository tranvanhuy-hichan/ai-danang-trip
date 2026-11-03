# Thiết kế cơ sở dữ liệu

PostgreSQL 16 + **PostGIS** (địa lý) + **pgvector** (RAG) + `pg_trgm` (tìm tên gần đúng). Khóa chính `uuid` (v7). Mọi bảng có `created_at`, `updated_at`; xóa mềm bằng `deleted_at` nơi cần. Tiền tệ lưu **số nguyên VND** (`bigint`, đơn vị đồng) + `currency` khi lưu ngoại tệ.

> **Đã triển khai:** schema thực tế nằm ở [`backend/db/schema.sql`](../../backend/db/schema.sql) (62 bảng, đã chạy qua Alembic). Nếu khác tài liệu này thì **file SQL là chuẩn**. Khác biệt đã chốt khi cài đặt: khóa chính dùng `gen_random_uuid()` (v4, không phải v7); enum lưu `text` + `CHECK`; thêm `poi_hour_exceptions`, `campaign_stats`, `languages`; `feed_events` chưa phân vùng theo tháng (làm khi dữ liệu lớn); kiểu `time_bucket`, `estimated` thêm vào `route_cache`.

## 1. ERD tổng quan (mức nhóm)
```
destinations ─┬─< pois >─┬─< poi_translations
              │          ├─< poi_hours
              │          ├─< poi_media
              │          ├─< poi_prices (menu/ticket)
              │          ├─>< tags (poi_tags)
              │          └─< ticket_types >─< inventory_slots
merchants ─< pois            merchants ─< merchant_verifications
users ─< tourist_profiles    users ─< merchants (owner)
users ─< trips ─< trip_members
trips ─< itineraries ─< itinerary_days ─< itinerary_items >─ pois
itineraries ─< itinerary_events
trips ─< budgets ─< expenses   trips ─< adaptation_proposals
events ─(optional)─ pois        feed_items ─ pois|events|articles
users ─< saved_items            feed_events
bookings ─< booking_items ─ ticket_types ; bookings ─< payments
vouchers ─< voucher_claims ─< voucher_redemptions
campaigns ─ pois
knowledge_docs ─< knowledge_chunks (vector)
agent_jobs ─< agent_steps      notifications      admin_audit_log
```

## 2. Bảng chi tiết (cột chính)

### 2.1 Nền tảng & người dùng
```sql
destinations(id, code, name, center geography(Point,4326), bbox geometry, timezone, default_currency, is_active)

users(id, email unique, password_hash null, role enum('tourist','merchant','admin'),
      admin_role enum('super_admin','moderator','content_editor','analyst') null,
      display_name, language, country_code, avatar_url, status enum('active','locked','deleted'),
      email_verified_at, last_login_at, is_guest bool)

oauth_accounts(id, user_id, provider, provider_uid, unique(provider, provider_uid))
refresh_tokens(id, user_id, token_hash, expires_at, revoked_at, device)
consents(id, user_id, type enum('location','notification','receipt_storage','personalization'), granted bool, at)

tourist_profiles(user_id pk, interests jsonb,           -- {"food":5,"culture":3}
                 dietary text[], default_pace, default_transport,
                 memory_summary text,                    -- bộ nhớ dài hạn do agent tóm tắt
                 preferred_currency)
```

### 2.2 POI & đối tác
```sql
merchants(id, owner_user_id, business_name, tax_code, phone, email, address,
          verification_status enum('unverified','pending','verified','rejected','suspended'),
          trust_score numeric(5,2), commission_rate numeric(4,2), badge_trusted bool)

merchant_verifications(id, merchant_id, status, reviewer_id, reason, reviewed_at)
verification_documents(id, verification_id, kind, storage_key, ocr_text)

pois(id, destination_id, merchant_id null,               -- null = dữ liệu do admin seed
     type enum('restaurant','cafe','hotel','attraction','activity','craft_village','spa','shopping','beach','temple','other'),
     slug unique, location geography(Point,4326) not null, address, ward, area_code,
     phone, website, price_level smallint,               -- 1..4
     avg_duration_min int, is_outdoor bool, indoor_alt_ok bool,
     rating_avg numeric(3,2), rating_count int,
     family_score smallint, accessibility_score smallint, walking_intensity smallint,
     bookable bool, status enum('draft','pending_review','approved','rejected','suspended'),
     source enum('admin','merchant','import'), popularity numeric, attributes jsonb,
     embedding vector(1024) null)                         -- cho tìm ngữ nghĩa
CREATE INDEX ON pois USING gist(location);
CREATE INDEX ON pois(destination_id, status, type);
CREATE INDEX ON pois USING gin(attributes);
CREATE INDEX ON pois USING hnsw(embedding vector_cosine_ops);

poi_translations(poi_id, lang, name, description, story, tips, is_machine bool, pk(poi_id,lang))
poi_hours(id, poi_id, weekday smallint, open_time, close_time, is_closed, note) -- + poi_hour_exceptions(date)
poi_media(id, poi_id, kind enum('image','video'), storage_key, caption, sort, status)
poi_prices(id, poi_id, name, kind enum('menu','ticket','service'), amount bigint, unit, pricing_model enum('per_person','per_group','per_child_discount'),
           child_amount bigint, source enum('merchant','admin','estimate'), valid_from, valid_to)
tags(id, code unique, kind enum('interest','cuisine','culture','vibe','audience'), name_i18n jsonb)
poi_tags(poi_id, tag_id, weight smallint, pk(poi_id,tag_id))
poi_amenities(poi_id, amenity_code, verified bool, pk(poi_id,amenity_code))
poi_reports(id, poi_id, user_id, reason, status, handled_by)
poi_audit_log(id, poi_id, actor_id, action, diff jsonb, at)
```

### 2.3 Chuyến đi & lịch trình
```sql
trips(id, user_id, destination_id, title, start_date, end_date, arrival_at, departure_at,
      lodging_poi_id null, lodging_location geography null,
      budget_total bigint, budget_mode enum('total','per_person_day'), currency, fx_rate_snapshot numeric,
      adults smallint, children jsonb,                     -- [{"age":2}]
      has_toddler bool, has_senior bool, mobility_limited bool,
      interests jsonb, pace, transport, wake_time, must_visit uuid[], must_avoid uuid[], dietary text[],
      language, status enum('draft','planned','active','completed','archived'))

itineraries(id, trip_id, version int, status enum('draft','active','superseded'), generated_by enum('agent','user','adaptation'),
            total_cost_est bigint, score numeric, params_hash, created_by, parent_version_id null, unique(trip_id, version))
itinerary_days(id, itinerary_id, day_index, date, theme, weather_snapshot jsonb, summary)
itinerary_items(id, day_id, seq smallint, poi_id null, type enum('visit','meal','transit','free','event','booking'),
                start_time time, end_time time, duration_min,
                cost_est_min bigint, cost_est_max bigint, price_source,
                travel_from_prev jsonb,                    -- {mode,distance_m,duration_min,estimated:bool}
                reason text, is_locked bool, note, event_id null, booking_id null)
itinerary_events(id, itinerary_id, actor enum('user','agent','system'), action, payload jsonb, at)   -- audit & học sở thích
adaptation_proposals(id, trip_id, itinerary_id, trigger enum('weather','event','poi_closed','budget'), severity,
                     reason, source, diff jsonb, status enum('pending','accepted','rejected','expired'), created_at, resolved_at)
```

### 2.4 Ngân sách
```sql
budgets(trip_id pk, total bigint, alloc jsonb, warn_threshold numeric default 0.8)
expenses(id, trip_id, item_id null, category enum('food','transport','lodging','sightseeing','shopping','other'),
         amount bigint, currency, amount_vnd bigint, paid_at, note, source enum('manual','ocr','booking'), receipt_key null, ocr_confidence numeric)
fx_rates(date, currency, rate_to_vnd, pk(date,currency))
```

### 2.5 Sự kiện, thời tiết, feed, nội dung
```sql
events(id, destination_id, poi_id null, title_i18n jsonb, description_i18n jsonb, category,
       location geography, start_at, end_at, rrule text null,         -- lặp: "FREQ=WEEKLY;BYDAY=SA,SU"
       time_of_day_start, time_of_day_end, status, source, impact jsonb) -- impact: {"closes_roads":true,...}
weather_cache(cell_id, hour_ts, temp, feels_like, pop, rain_mm, wind, uv, condition, fetched_at, pk(cell_id,hour_ts))
route_cache(id, from_poi, to_poi, mode, time_bucket, distance_m, duration_s, provider, fetched_at, unique(from_poi,to_poi,mode,time_bucket))

articles(id, kind enum('culture','food','festival','guide'), slug, status, author_id)
article_translations(article_id, lang, title, body, cover_key)
feed_items(id, kind enum('poi','article','event','voucher','tour'), ref_id, boost_campaign_id null, status, published_at, tags uuid[])
saved_items(id, user_id, ref_kind, ref_id, collection_id null, created_at, unique(user_id,ref_kind,ref_id))
collections(id, user_id, name)
feed_events(id, user_id null, session_id, item_id, type enum('impression','view','save','add_to_itinerary','skip','share'), at, ctx jsonb)  -- partition theo tháng
poi_stats_daily(poi_id, date, impressions, views, saves, adds, bookings, revenue, pk(poi_id,date))
```

### 2.6 Đặt vé, voucher, quảng bá
```sql
ticket_types(id, poi_id, name, price bigint, child_price bigint, capacity_per_slot int, refund_policy jsonb, is_active)
inventory_slots(id, ticket_type_id, slot_date, slot_time, capacity, held int, sold int, unique(ticket_type_id,slot_date,slot_time))
bookings(id, user_id, trip_id null, status enum('held','pending_payment','paid','cancelled','refunded','checked_in','expired'),
         hold_expires_at, total bigint, price_snapshot jsonb, qr_token, created_at)
booking_items(id, booking_id, ticket_type_id, slot_id, qty_adult, qty_child, unit_price)
payments(id, booking_id, provider, provider_ref, amount, status, idempotency_key unique, raw jsonb)
vouchers(id, merchant_id, poi_id, code, kind, value, min_spend, valid_from, valid_to, time_window, quota, used, audience jsonb, status)
voucher_claims(id, voucher_id, user_id, qr_token, claimed_at, expires_at, status)
voucher_redemptions(id, claim_id, merchant_user_id, at)
campaigns(id, merchant_id, poi_id, plan, target jsonb, budget bigint, start_at, end_at, status, approved_by)
```

### 2.7 AI / vận hành
```sql
knowledge_docs(id, destination_id, kind, title, lang, source_url, status, reviewed_by)
knowledge_chunks(id, doc_id, lang, content, embedding vector(1024), meta jsonb)   -- HNSW index
chat_sessions(id, user_id, trip_id null, summary, lang) ; chat_messages(id, session_id, role, content, tool_calls jsonb, tokens, at)
agent_jobs(id, user_id, trip_id, kind enum('generate','ai_edit','adapt','chat'), status, input jsonb, output jsonb, error, started_at, ended_at, cost_tokens, cost_usd)
agent_steps(id, job_id, seq, agent, skill, input jsonb, output jsonb, duration_ms, ok)    -- truy vết/giám sát
agent_feedback(id, job_id, user_id, rating, comment)
notifications(id, user_id, kind, payload jsonb, channel, read_at, sent_at)
admin_audit_log(id, actor_id, entity, entity_id, action, before jsonb, after jsonb, at)
```

### 2.8 Đa ngôn ngữ (10 ngôn ngữ)
```sql
languages(code pk, name_native, name_en, is_active, is_rtl bool default false, sort)   -- vi,en,ko,zh-Hans,ja,ru,fr,de,es,th
-- Mọi bảng *_translations dùng lang → FK languages(code); thêm cột:
--   is_machine bool, reviewed_by uuid null, source_lang text, updated_at
-- Cột i18n jsonb (tags.name_i18n, events.title_i18n…) dùng khóa = mã ngôn ngữ; thiếu khóa → fallback 'en' → 'vi'.
-- Tìm kiếm tên: pg_trgm trên poi_translations(name) theo từng lang + unaccent cho vi/fr/es/de.
-- knowledge_chunks.embedding dùng mô hình embedding ĐA NGÔN NGỮ (một không gian vector chung cho 10 ngôn ngữ).
```

## 3. Truy vấn then chốt
```sql
-- Ứng viên POI cho một vùng, đang mở theo giờ, hợp ngân sách
SELECT p.* FROM pois p
WHERE p.destination_id=$1 AND p.status='approved'
  AND ST_DWithin(p.location, $2::geography, $3)
  AND p.price_level <= $4
  AND (NOT $5 OR p.accessibility_score >= 60)       -- cờ xe đẩy/hạn chế vận động
  AND EXISTS (SELECT 1 FROM poi_hours h WHERE h.poi_id=p.id AND h.weekday=$6 AND NOT h.is_closed AND h.open_time <= $7 AND h.close_time >= $8)
ORDER BY popularity DESC LIMIT 200;
```

## 4. Quy ước & lưu ý
- **Ràng buộc**: CHECK `end_date >= start_date`; `inventory_slots.sold + held <= capacity`; unique `(itinerary_id,day_index)`; FK `ON DELETE` phù hợp (cascade cho phụ thuộc, restrict cho tham chiếu).
- **Đặt vé**: cập nhật tồn bằng `UPDATE … SET held=held+$n WHERE held+sold+$n <= capacity RETURNING` (nguyên tử).
- **Phân vùng**: `feed_events`, `agent_steps` theo tháng; tổng hợp sang `poi_stats_daily` bằng job.
- **Retention**: ảnh hóa đơn & log hội thoại theo chính sách (vd. 12 tháng / xóa theo yêu cầu).
- **Migration**: công cụ có version (Prisma/Alembic/Flyway); seed riêng `db/seed/` (POI Đà Nẵng, tags, events lặp, knowledge).
- **Seed P0 tối thiểu**: ~80–120 POI Đà Nẵng đủ loại (kèm giờ, giá, tọa độ, tags), ~15 sự kiện (cầu Rồng phun lửa T7/CN…), ~30 tài liệu văn hóa song ngữ.
