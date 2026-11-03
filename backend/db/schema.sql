-- DanangTrip AI — schema PostgreSQL 16 (PostGIS + pgvector)
-- Nguồn thiết kế: docs/architecture/02-thiet-ke-co-so-du-lieu.md
-- Quy ước: khóa chính uuid (gen_random_uuid), enum = text + CHECK (dễ migrate), tiền = bigint VND.

CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS vector;
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE EXTENSION IF NOT EXISTS unaccent;

-- =====================================================================
-- 1. Tham chiếu: ngôn ngữ, điểm đến
-- =====================================================================
CREATE TABLE languages (
    code        text PRIMARY KEY,                -- vi,en,ko,zh-Hans,ja,ru,fr,de,es,th
    name_native text NOT NULL,
    name_en     text NOT NULL,
    is_active   boolean NOT NULL DEFAULT true,
    is_rtl      boolean NOT NULL DEFAULT false,
    sort        smallint NOT NULL DEFAULT 0
);

CREATE TABLE destinations (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    code             text NOT NULL UNIQUE,       -- 'danang'
    name             text NOT NULL,
    center           geography(Point,4326) NOT NULL,
    bbox             geometry(Polygon,4326),
    timezone         text NOT NULL DEFAULT 'Asia/Ho_Chi_Minh',
    default_currency text NOT NULL DEFAULT 'VND',
    is_active        boolean NOT NULL DEFAULT true,
    created_at       timestamptz NOT NULL DEFAULT now(),
    updated_at       timestamptz NOT NULL DEFAULT now()
);

-- =====================================================================
-- 2. Người dùng & xác thực (F17)
-- =====================================================================
CREATE TABLE users (
    id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    email           text UNIQUE,                 -- null cho guest
    password_hash   text,
    role            text NOT NULL DEFAULT 'tourist' CHECK (role IN ('tourist','merchant','admin')),
    admin_role      text CHECK (admin_role IN ('super_admin','moderator','content_editor','analyst')),
    display_name    text,
    language        text NOT NULL DEFAULT 'en' REFERENCES languages(code),
    country_code    char(2),
    avatar_url      text,
    status          text NOT NULL DEFAULT 'active' CHECK (status IN ('active','locked','deleted')),
    is_guest        boolean NOT NULL DEFAULT false,
    email_verified_at timestamptz,
    last_login_at   timestamptz,
    deleted_at      timestamptz,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT users_admin_role_chk CHECK ((role = 'admin') = (admin_role IS NOT NULL)),
    CONSTRAINT users_email_chk CHECK (is_guest OR email IS NOT NULL)
);
CREATE UNIQUE INDEX users_email_lower_uq ON users (lower(email)) WHERE email IS NOT NULL;

CREATE TABLE oauth_accounts (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id      uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    provider     text NOT NULL,
    provider_uid text NOT NULL,
    created_at   timestamptz NOT NULL DEFAULT now(),
    UNIQUE (provider, provider_uid)
);

CREATE TABLE refresh_tokens (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token_hash text NOT NULL UNIQUE,
    device     text,
    expires_at timestamptz NOT NULL,
    revoked_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX refresh_tokens_user_idx ON refresh_tokens(user_id);

CREATE TABLE consents (
    id      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    type    text NOT NULL CHECK (type IN ('location','notification','receipt_storage','personalization')),
    granted boolean NOT NULL,
    at      timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX consents_user_idx ON consents(user_id, type, at DESC);

CREATE TABLE tourist_profiles (
    user_id           uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    interests         jsonb NOT NULL DEFAULT '{}',          -- {"food":5,"culture":3}
    dietary           text[] NOT NULL DEFAULT '{}',
    default_pace      text CHECK (default_pace IN ('relaxed','normal','busy')),
    default_transport text,
    memory_summary    text,                                  -- bộ nhớ dài hạn do agent tóm tắt
    preferred_currency text NOT NULL DEFAULT 'VND',
    created_at        timestamptz NOT NULL DEFAULT now(),
    updated_at        timestamptz NOT NULL DEFAULT now()
);

-- =====================================================================
-- 3. Đối tác & xác thực (F09, F10)
-- =====================================================================
CREATE TABLE merchants (
    id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_user_id       uuid NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    business_name       text NOT NULL,
    tax_code            text,
    phone               text,
    email               text,
    address             text,
    verification_status text NOT NULL DEFAULT 'unverified'
                        CHECK (verification_status IN ('unverified','pending','verified','rejected','suspended')),
    trust_score         numeric(5,2) NOT NULL DEFAULT 0,
    commission_rate     numeric(4,2) NOT NULL DEFAULT 0,
    badge_trusted       boolean NOT NULL DEFAULT false,
    deleted_at          timestamptz,
    created_at          timestamptz NOT NULL DEFAULT now(),
    updated_at          timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX merchants_owner_idx ON merchants(owner_user_id);

CREATE TABLE merchant_verifications (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    merchant_id uuid NOT NULL REFERENCES merchants(id) ON DELETE CASCADE,
    status      text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','approved','rejected')),
    reviewer_id uuid REFERENCES users(id),
    reason      text,
    reviewed_at timestamptz,
    created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX merchant_verifications_status_idx ON merchant_verifications(status, created_at);

CREATE TABLE verification_documents (
    id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    verification_id uuid NOT NULL REFERENCES merchant_verifications(id) ON DELETE CASCADE,
    kind            text NOT NULL CHECK (kind IN ('business_license','storefront_photo','representative_id','other')),
    storage_key     text NOT NULL,
    ocr_text        text,
    created_at      timestamptz NOT NULL DEFAULT now()
);

-- =====================================================================
-- 4. POI (F09) + tags, tiện ích
-- =====================================================================
CREATE TABLE tags (
    id        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    code      text NOT NULL UNIQUE,
    kind      text NOT NULL CHECK (kind IN ('interest','cuisine','culture','vibe','audience')),
    name_i18n jsonb NOT NULL DEFAULT '{}'             -- {"vi":"...","en":"..."}
);

CREATE TABLE pois (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    destination_id   uuid NOT NULL REFERENCES destinations(id),
    merchant_id      uuid REFERENCES merchants(id) ON DELETE SET NULL,   -- null = admin/import
    type             text NOT NULL CHECK (type IN ('restaurant','cafe','hotel','attraction','activity',
                                  'craft_village','spa','shopping','beach','temple','museum','market','other')),
    slug             text NOT NULL UNIQUE,
    location         geography(Point,4326) NOT NULL,
    address          text,
    ward             text,
    area_code        text,                           -- son_tra, my_khe, hai_chau, ngu_hanh_son, hoi_an, ba_na...
    phone            text,
    website          text,
    price_level      smallint CHECK (price_level BETWEEN 1 AND 4),
    avg_duration_min int CHECK (avg_duration_min > 0),
    is_outdoor       boolean NOT NULL DEFAULT false,
    indoor_alt_ok    boolean NOT NULL DEFAULT false,
    rating_avg       numeric(3,2),
    rating_count     int NOT NULL DEFAULT 0,
    family_score     smallint CHECK (family_score BETWEEN 0 AND 100),
    accessibility_score smallint CHECK (accessibility_score BETWEEN 0 AND 100),
    walking_intensity smallint CHECK (walking_intensity BETWEEN 1 AND 5),
    bookable         boolean NOT NULL DEFAULT false,
    status           text NOT NULL DEFAULT 'draft'
                     CHECK (status IN ('draft','pending_review','approved','rejected','suspended')),
    source           text NOT NULL DEFAULT 'merchant' CHECK (source IN ('admin','merchant','import')),
    popularity       numeric NOT NULL DEFAULT 0,
    attributes       jsonb NOT NULL DEFAULT '{}',
    embedding        vector(1024),
    deleted_at       timestamptz,
    created_at       timestamptz NOT NULL DEFAULT now(),
    updated_at       timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX pois_location_gix   ON pois USING gist (location);
CREATE INDEX pois_dest_status_idx ON pois (destination_id, status, type);
CREATE INDEX pois_area_idx       ON pois (area_code) WHERE status = 'approved';
CREATE INDEX pois_merchant_idx   ON pois (merchant_id);
CREATE INDEX pois_attributes_gin ON pois USING gin (attributes);
CREATE INDEX pois_embedding_hnsw ON pois USING hnsw (embedding vector_cosine_ops);

CREATE TABLE poi_translations (
    poi_id      uuid NOT NULL REFERENCES pois(id) ON DELETE CASCADE,
    lang        text NOT NULL REFERENCES languages(code),
    name        text NOT NULL,
    description text,
    story       text,
    tips        text,
    is_machine  boolean NOT NULL DEFAULT false,
    reviewed_by uuid REFERENCES users(id),
    source_lang text,
    updated_at  timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (poi_id, lang)
);
CREATE INDEX poi_translations_name_trgm ON poi_translations USING gin (name gin_trgm_ops);

CREATE TABLE poi_hours (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    poi_id     uuid NOT NULL REFERENCES pois(id) ON DELETE CASCADE,
    weekday    smallint NOT NULL CHECK (weekday BETWEEN 0 AND 6),   -- 0 = Chủ nhật
    open_time  time,
    close_time time,
    is_closed  boolean NOT NULL DEFAULT false,
    note       text,
    CONSTRAINT poi_hours_times_chk CHECK (is_closed OR (open_time IS NOT NULL AND close_time IS NOT NULL))
);
CREATE INDEX poi_hours_poi_idx ON poi_hours(poi_id, weekday);

CREATE TABLE poi_hour_exceptions (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    poi_id     uuid NOT NULL REFERENCES pois(id) ON DELETE CASCADE,
    date       date NOT NULL,
    open_time  time,
    close_time time,
    is_closed  boolean NOT NULL DEFAULT false,
    note       text,
    UNIQUE (poi_id, date)
);

CREATE TABLE poi_media (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    poi_id      uuid NOT NULL REFERENCES pois(id) ON DELETE CASCADE,
    kind        text NOT NULL CHECK (kind IN ('image','video')),
    storage_key text NOT NULL,
    caption     text,
    sort        smallint NOT NULL DEFAULT 0,
    status      text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','approved','rejected')),
    created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX poi_media_poi_idx ON poi_media(poi_id, sort);

CREATE TABLE poi_prices (
    id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    poi_id        uuid NOT NULL REFERENCES pois(id) ON DELETE CASCADE,
    name          text NOT NULL,
    kind          text NOT NULL CHECK (kind IN ('menu','ticket','service')),
    amount        bigint NOT NULL CHECK (amount >= 0),
    unit          text,
    pricing_model text NOT NULL DEFAULT 'per_person'
                  CHECK (pricing_model IN ('per_person','per_group','per_child_discount')),
    child_amount  bigint CHECK (child_amount >= 0),
    source        text NOT NULL DEFAULT 'estimate' CHECK (source IN ('merchant','admin','estimate')),
    valid_from    date,
    valid_to      date,
    created_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX poi_prices_poi_idx ON poi_prices(poi_id, kind);

CREATE TABLE poi_tags (
    poi_id uuid NOT NULL REFERENCES pois(id) ON DELETE CASCADE,
    tag_id uuid NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
    weight smallint NOT NULL DEFAULT 3 CHECK (weight BETWEEN 1 AND 5),
    PRIMARY KEY (poi_id, tag_id)
);
CREATE INDEX poi_tags_tag_idx ON poi_tags(tag_id);

CREATE TABLE poi_amenities (
    poi_id       uuid NOT NULL REFERENCES pois(id) ON DELETE CASCADE,
    amenity_code text NOT NULL,        -- kid_chair, baby_changing, stroller_ok, wheelchair, elevator, parking, aircon, wc, wifi, ...
    verified     boolean NOT NULL DEFAULT false,
    PRIMARY KEY (poi_id, amenity_code)
);

CREATE TABLE poi_reports (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    poi_id     uuid NOT NULL REFERENCES pois(id) ON DELETE CASCADE,
    user_id    uuid REFERENCES users(id) ON DELETE SET NULL,
    reason     text NOT NULL,
    status     text NOT NULL DEFAULT 'open' CHECK (status IN ('open','accepted','dismissed')),
    handled_by uuid REFERENCES users(id),
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE poi_audit_log (
    id       uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    poi_id   uuid NOT NULL REFERENCES pois(id) ON DELETE CASCADE,
    actor_id uuid REFERENCES users(id) ON DELETE SET NULL,
    action   text NOT NULL,
    diff     jsonb,
    at       timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX poi_audit_poi_idx ON poi_audit_log(poi_id, at DESC);

-- =====================================================================
-- 5. Sự kiện, thời tiết, tuyến đường (F04, F07)
-- =====================================================================
CREATE TABLE events (
    id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    destination_id     uuid NOT NULL REFERENCES destinations(id),
    poi_id             uuid REFERENCES pois(id) ON DELETE SET NULL,
    slug               text UNIQUE,
    title_i18n         jsonb NOT NULL,
    description_i18n   jsonb NOT NULL DEFAULT '{}',
    category           text NOT NULL,                 -- show, festival, market, closure, ...
    location           geography(Point,4326),
    start_at           timestamptz NOT NULL,          -- mốc đầu tiên (anchor) của chuỗi lặp
    end_at             timestamptz,
    rrule              text,                          -- "FREQ=WEEKLY;BYDAY=SA,SU"
    time_of_day_start  time,
    time_of_day_end    time,
    status             text NOT NULL DEFAULT 'published' CHECK (status IN ('draft','published','cancelled')),
    source             text,
    impact             jsonb NOT NULL DEFAULT '{}',   -- {"closes_roads":true,"outdoor":true}
    created_by         uuid REFERENCES users(id),
    created_at         timestamptz NOT NULL DEFAULT now(),
    updated_at         timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT events_range_chk CHECK (end_at IS NULL OR end_at >= start_at)
);
CREATE INDEX events_dest_time_idx ON events(destination_id, status, start_at);
CREATE INDEX events_location_gix  ON events USING gist (location);

CREATE TABLE weather_cache (
    cell_id    text NOT NULL,                 -- ô lưới (vd. geohash 5 ký tự)
    hour_ts    timestamptz NOT NULL,
    temp       numeric(4,1),
    feels_like numeric(4,1),
    pop        numeric(3,2),                  -- xác suất mưa 0..1
    rain_mm    numeric(5,1),
    wind       numeric(4,1),
    uv         numeric(3,1),
    condition  text,
    fetched_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (cell_id, hour_ts)
);

CREATE TABLE route_cache (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    from_poi    uuid NOT NULL REFERENCES pois(id) ON DELETE CASCADE,
    to_poi      uuid NOT NULL REFERENCES pois(id) ON DELETE CASCADE,
    mode        text NOT NULL CHECK (mode IN ('taxi','motorbike','car','walk','bus')),
    time_bucket text NOT NULL DEFAULT 'any',   -- vd. 'peak' | 'offpeak' | 'any'
    distance_m  int NOT NULL,
    duration_s  int NOT NULL,
    provider    text NOT NULL,
    estimated   boolean NOT NULL DEFAULT false,
    fetched_at  timestamptz NOT NULL DEFAULT now(),
    UNIQUE (from_poi, to_poi, mode, time_bucket)
);

-- =====================================================================
-- 6. Chuyến đi & lịch trình (F01, F02, F03)
-- =====================================================================
CREATE TABLE trips (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id          uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    destination_id   uuid NOT NULL REFERENCES destinations(id),
    title            text,
    start_date       date NOT NULL,
    end_date         date NOT NULL,
    arrival_at       timestamptz,
    departure_at     timestamptz,
    lodging_poi_id   uuid REFERENCES pois(id) ON DELETE SET NULL,
    lodging_location geography(Point,4326),
    budget_total     bigint CHECK (budget_total >= 0),
    budget_mode      text NOT NULL DEFAULT 'total' CHECK (budget_mode IN ('total','per_person_day')),
    currency         text NOT NULL DEFAULT 'VND',
    fx_rate_snapshot numeric,
    adults           smallint NOT NULL DEFAULT 1 CHECK (adults >= 0),
    children         jsonb NOT NULL DEFAULT '[]',       -- [{"age":2}]
    has_toddler      boolean NOT NULL DEFAULT false,
    has_senior       boolean NOT NULL DEFAULT false,
    mobility_limited boolean NOT NULL DEFAULT false,
    interests        jsonb NOT NULL DEFAULT '{}',
    pace             text CHECK (pace IN ('relaxed','normal','busy')),
    transport        text,
    wake_time        time,
    must_visit       uuid[] NOT NULL DEFAULT '{}',
    must_avoid       uuid[] NOT NULL DEFAULT '{}',
    dietary          text[] NOT NULL DEFAULT '{}',
    language         text NOT NULL DEFAULT 'en' REFERENCES languages(code),
    status           text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','planned','active','completed','archived')),
    deleted_at       timestamptz,
    created_at       timestamptz NOT NULL DEFAULT now(),
    updated_at       timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT trips_dates_chk CHECK (end_date >= start_date)
);
CREATE INDEX trips_user_idx   ON trips(user_id, status);
CREATE INDEX trips_active_idx ON trips(start_date, end_date) WHERE status IN ('planned','active');

CREATE TABLE trip_members (
    id      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id uuid NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    user_id uuid REFERENCES users(id) ON DELETE SET NULL,
    name    text,
    age     smallint,
    role    text NOT NULL DEFAULT 'member' CHECK (role IN ('owner','member'))
);
CREATE INDEX trip_members_trip_idx ON trip_members(trip_id);

CREATE TABLE itineraries (
    id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id           uuid NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    version           int NOT NULL,
    status            text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','active','superseded')),
    generated_by      text NOT NULL CHECK (generated_by IN ('agent','user','adaptation')),
    total_cost_est    bigint,
    score             numeric,
    params_hash       text,
    created_by        uuid REFERENCES users(id),
    parent_version_id uuid REFERENCES itineraries(id) ON DELETE SET NULL,
    created_at        timestamptz NOT NULL DEFAULT now(),
    UNIQUE (trip_id, version)
);
CREATE UNIQUE INDEX itineraries_one_active_uq ON itineraries(trip_id) WHERE status = 'active';

CREATE TABLE itinerary_days (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    itinerary_id     uuid NOT NULL REFERENCES itineraries(id) ON DELETE CASCADE,
    day_index        smallint NOT NULL,
    date             date NOT NULL,
    theme            text,
    weather_snapshot jsonb,
    summary          text,
    UNIQUE (itinerary_id, day_index)
);

CREATE TABLE itinerary_items (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    day_id           uuid NOT NULL REFERENCES itinerary_days(id) ON DELETE CASCADE,
    seq              smallint NOT NULL,
    poi_id           uuid REFERENCES pois(id) ON DELETE SET NULL,
    type             text NOT NULL CHECK (type IN ('visit','meal','transit','free','event','booking')),
    start_time       time,
    end_time         time,
    duration_min     int,
    cost_est_min     bigint NOT NULL DEFAULT 0,
    cost_est_max     bigint NOT NULL DEFAULT 0,
    price_source     text,
    travel_from_prev jsonb,                         -- {mode,distance_m,duration_min,estimated}
    reason           text,
    is_locked        boolean NOT NULL DEFAULT false,
    note             text,
    event_id         uuid REFERENCES events(id) ON DELETE SET NULL,
    booking_id       uuid,                           -- FK thêm sau khi có bảng bookings
    UNIQUE (day_id, seq) DEFERRABLE INITIALLY DEFERRED,
    CONSTRAINT items_time_chk CHECK (end_time IS NULL OR start_time IS NULL OR end_time >= start_time),
    CONSTRAINT items_cost_chk CHECK (cost_est_max >= cost_est_min)
);
CREATE INDEX itinerary_items_poi_idx ON itinerary_items(poi_id);

CREATE TABLE itinerary_events (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    itinerary_id uuid NOT NULL REFERENCES itineraries(id) ON DELETE CASCADE,
    actor        text NOT NULL CHECK (actor IN ('user','agent','system')),
    action       text NOT NULL,                    -- add_item, remove_item, reorder, lock, ai_edit, ...
    payload      jsonb NOT NULL DEFAULT '{}',
    at           timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX itinerary_events_idx ON itinerary_events(itinerary_id, at DESC);

CREATE TABLE adaptation_proposals (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id      uuid NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    itinerary_id uuid NOT NULL REFERENCES itineraries(id) ON DELETE CASCADE,
    trigger      text NOT NULL CHECK (trigger IN ('weather','event','poi_closed','budget')),
    severity     text NOT NULL DEFAULT 'medium' CHECK (severity IN ('low','medium','high')),
    reason       text NOT NULL,
    source       text,
    diff         jsonb NOT NULL,
    status       text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','accepted','rejected','expired')),
    created_at   timestamptz NOT NULL DEFAULT now(),
    resolved_at  timestamptz
);
CREATE INDEX adaptation_trip_idx ON adaptation_proposals(trip_id, status, created_at DESC);

-- =====================================================================
-- 7. Ngân sách (F05, F15)
-- =====================================================================
CREATE TABLE budgets (
    trip_id        uuid PRIMARY KEY REFERENCES trips(id) ON DELETE CASCADE,
    total          bigint NOT NULL CHECK (total >= 0),
    alloc          jsonb NOT NULL DEFAULT '{}',        -- {"food":0.35,"transport":0.1,...}
    warn_threshold numeric(3,2) NOT NULL DEFAULT 0.80,
    updated_at     timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE fx_rates (
    date        date NOT NULL,
    currency    text NOT NULL,
    rate_to_vnd numeric NOT NULL,
    PRIMARY KEY (date, currency)
);

CREATE TABLE expenses (
    id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id        uuid NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    item_id        uuid REFERENCES itinerary_items(id) ON DELETE SET NULL,
    category       text NOT NULL CHECK (category IN ('food','transport','lodging','sightseeing','shopping','other')),
    amount         bigint NOT NULL CHECK (amount >= 0),
    currency       text NOT NULL DEFAULT 'VND',
    amount_vnd     bigint NOT NULL CHECK (amount_vnd >= 0),
    paid_at        timestamptz NOT NULL DEFAULT now(),
    note           text,
    source         text NOT NULL DEFAULT 'manual' CHECK (source IN ('manual','ocr','booking')),
    receipt_key    text,
    ocr_confidence numeric(3,2),
    created_at     timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX expenses_trip_idx ON expenses(trip_id, paid_at);

-- =====================================================================
-- 8. Nội dung, feed (F06, F08)
-- =====================================================================
CREATE TABLE articles (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    kind       text NOT NULL CHECK (kind IN ('culture','food','festival','guide')),
    slug       text NOT NULL UNIQUE,
    status     text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','published','archived')),
    author_id  uuid REFERENCES users(id),
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE article_translations (
    article_id uuid NOT NULL REFERENCES articles(id) ON DELETE CASCADE,
    lang       text NOT NULL REFERENCES languages(code),
    title      text NOT NULL,
    body       text NOT NULL,
    cover_key  text,
    is_machine boolean NOT NULL DEFAULT false,
    PRIMARY KEY (article_id, lang)
);

CREATE TABLE feed_items (
    id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    kind              text NOT NULL CHECK (kind IN ('poi','article','event','voucher','tour')),
    ref_id            uuid NOT NULL,                      -- trỏ tới pois/articles/events/vouchers (polymorphic)
    boost_campaign_id uuid,                               -- FK thêm sau khi có campaigns
    status            text NOT NULL DEFAULT 'published' CHECK (status IN ('draft','published','hidden')),
    published_at      timestamptz NOT NULL DEFAULT now(),
    tags              uuid[] NOT NULL DEFAULT '{}',
    UNIQUE (kind, ref_id)
);
CREATE INDEX feed_items_pub_idx ON feed_items(status, published_at DESC);
CREATE INDEX feed_items_tags_gin ON feed_items USING gin (tags);

CREATE TABLE collections (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name       text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX collections_user_idx ON collections(user_id);

CREATE TABLE saved_items (
    id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id       uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    ref_kind      text NOT NULL CHECK (ref_kind IN ('poi','article','event','voucher','tour')),
    ref_id        uuid NOT NULL,
    collection_id uuid REFERENCES collections(id) ON DELETE SET NULL,
    created_at    timestamptz NOT NULL DEFAULT now(),
    UNIQUE (user_id, ref_kind, ref_id)
);

CREATE TABLE feed_events (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    uuid REFERENCES users(id) ON DELETE SET NULL,
    session_id text,
    item_id    uuid REFERENCES feed_items(id) ON DELETE CASCADE,
    poi_id     uuid REFERENCES pois(id) ON DELETE CASCADE,
    type       text NOT NULL CHECK (type IN ('impression','view','save','add_to_itinerary','skip','share')),
    at         timestamptz NOT NULL DEFAULT now(),
    ctx        jsonb NOT NULL DEFAULT '{}'
);
CREATE INDEX feed_events_poi_idx  ON feed_events(poi_id, at);
CREATE INDEX feed_events_user_idx ON feed_events(user_id, at DESC);

CREATE TABLE poi_stats_daily (
    poi_id      uuid NOT NULL REFERENCES pois(id) ON DELETE CASCADE,
    date        date NOT NULL,
    impressions int NOT NULL DEFAULT 0,
    views       int NOT NULL DEFAULT 0,
    saves       int NOT NULL DEFAULT 0,
    adds        int NOT NULL DEFAULT 0,
    bookings    int NOT NULL DEFAULT 0,
    revenue     bigint NOT NULL DEFAULT 0,
    PRIMARY KEY (poi_id, date)
);

-- =====================================================================
-- 9. Đặt vé, thanh toán, voucher, quảng bá (F12, F14, F18)
-- =====================================================================
CREATE TABLE ticket_types (
    id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    poi_id            uuid NOT NULL REFERENCES pois(id) ON DELETE CASCADE,
    name              text NOT NULL,
    price             bigint NOT NULL CHECK (price >= 0),
    child_price       bigint CHECK (child_price >= 0),
    capacity_per_slot int,
    refund_policy     jsonb NOT NULL DEFAULT '{}',
    is_active         boolean NOT NULL DEFAULT true,
    created_at        timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE inventory_slots (
    id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    ticket_type_id uuid NOT NULL REFERENCES ticket_types(id) ON DELETE CASCADE,
    slot_date      date NOT NULL,
    slot_time      time NOT NULL DEFAULT '00:00',
    capacity       int NOT NULL CHECK (capacity >= 0),
    held           int NOT NULL DEFAULT 0 CHECK (held >= 0),
    sold           int NOT NULL DEFAULT 0 CHECK (sold >= 0),
    UNIQUE (ticket_type_id, slot_date, slot_time),
    CONSTRAINT inventory_cap_chk CHECK (held + sold <= capacity)
);

CREATE TABLE bookings (
    id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id         uuid NOT NULL REFERENCES users(id),
    trip_id         uuid REFERENCES trips(id) ON DELETE SET NULL,
    status          text NOT NULL DEFAULT 'held'
                    CHECK (status IN ('held','pending_payment','paid','cancelled','refunded','checked_in','expired')),
    hold_expires_at timestamptz,
    total           bigint NOT NULL DEFAULT 0 CHECK (total >= 0),
    price_snapshot  jsonb NOT NULL DEFAULT '{}',
    qr_token        text UNIQUE,
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX bookings_user_idx ON bookings(user_id, created_at DESC);
CREATE INDEX bookings_hold_idx ON bookings(hold_expires_at) WHERE status = 'held';

CREATE TABLE booking_items (
    id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    booking_id     uuid NOT NULL REFERENCES bookings(id) ON DELETE CASCADE,
    ticket_type_id uuid NOT NULL REFERENCES ticket_types(id),
    slot_id        uuid NOT NULL REFERENCES inventory_slots(id),
    qty_adult      int NOT NULL DEFAULT 0 CHECK (qty_adult >= 0),
    qty_child      int NOT NULL DEFAULT 0 CHECK (qty_child >= 0),
    unit_price     bigint NOT NULL CHECK (unit_price >= 0)
);

ALTER TABLE itinerary_items
    ADD CONSTRAINT itinerary_items_booking_fk FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE SET NULL;

CREATE TABLE payments (
    id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    booking_id      uuid NOT NULL REFERENCES bookings(id),
    provider        text NOT NULL,
    provider_ref    text,
    amount          bigint NOT NULL CHECK (amount >= 0),
    status          text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','succeeded','failed','refunded')),
    idempotency_key text NOT NULL UNIQUE,
    raw             jsonb,
    created_at      timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX payments_booking_idx ON payments(booking_id);

CREATE TABLE vouchers (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    merchant_id uuid NOT NULL REFERENCES merchants(id) ON DELETE CASCADE,
    poi_id      uuid REFERENCES pois(id) ON DELETE CASCADE,
    code        text NOT NULL UNIQUE,
    kind        text NOT NULL CHECK (kind IN ('percent','amount','gift','combo')),
    value       bigint NOT NULL DEFAULT 0,
    min_spend   bigint NOT NULL DEFAULT 0,
    valid_from  timestamptz NOT NULL,
    valid_to    timestamptz NOT NULL,
    time_window jsonb,                              -- {"from":"17:00","to":"21:00","days":[6,0]}
    quota       int NOT NULL CHECK (quota >= 0),
    used        int NOT NULL DEFAULT 0 CHECK (used >= 0),
    audience    jsonb NOT NULL DEFAULT '{}',
    status      text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','active','paused','expired')),
    created_at  timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT vouchers_range_chk CHECK (valid_to > valid_from),
    CONSTRAINT vouchers_used_chk CHECK (used <= quota)
);

CREATE TABLE voucher_claims (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    voucher_id uuid NOT NULL REFERENCES vouchers(id) ON DELETE CASCADE,
    user_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    qr_token   text NOT NULL UNIQUE,
    claimed_at timestamptz NOT NULL DEFAULT now(),
    expires_at timestamptz NOT NULL,
    status     text NOT NULL DEFAULT 'claimed' CHECK (status IN ('claimed','redeemed','expired'))
);
CREATE INDEX voucher_claims_user_idx ON voucher_claims(user_id);

CREATE TABLE voucher_redemptions (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    claim_id         uuid NOT NULL UNIQUE REFERENCES voucher_claims(id) ON DELETE CASCADE,   -- 1 lần dùng
    merchant_user_id uuid NOT NULL REFERENCES users(id),
    at               timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE campaigns (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    merchant_id uuid NOT NULL REFERENCES merchants(id) ON DELETE CASCADE,
    poi_id      uuid NOT NULL REFERENCES pois(id) ON DELETE CASCADE,
    plan        text NOT NULL CHECK (plan IN ('featured_feed','boost_planner','event_highlight')),
    target      jsonb NOT NULL DEFAULT '{}',
    budget      bigint NOT NULL DEFAULT 0 CHECK (budget >= 0),
    start_at    timestamptz NOT NULL,
    end_at      timestamptz NOT NULL,
    status      text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','approved','rejected','running','ended')),
    approved_by uuid REFERENCES users(id),
    created_at  timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT campaigns_range_chk CHECK (end_at > start_at)
);

ALTER TABLE feed_items
    ADD CONSTRAINT feed_items_campaign_fk FOREIGN KEY (boost_campaign_id) REFERENCES campaigns(id) ON DELETE SET NULL;

CREATE TABLE campaign_stats (
    campaign_id uuid NOT NULL REFERENCES campaigns(id) ON DELETE CASCADE,
    date        date NOT NULL,
    impressions int NOT NULL DEFAULT 0,
    clicks      int NOT NULL DEFAULT 0,
    conversions int NOT NULL DEFAULT 0,
    cost        bigint NOT NULL DEFAULT 0,
    PRIMARY KEY (campaign_id, date)
);

-- =====================================================================
-- 10. AI / vận hành (F06, agent)
-- =====================================================================
CREATE TABLE knowledge_docs (
    id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    destination_id uuid NOT NULL REFERENCES destinations(id),
    poi_id         uuid REFERENCES pois(id) ON DELETE SET NULL,
    kind           text NOT NULL CHECK (kind IN ('history','culture','food','festival','etiquette','practical')),
    slug           text UNIQUE,
    title          text NOT NULL,
    lang           text NOT NULL REFERENCES languages(code),
    source_url     text,
    status         text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','published','archived')),
    reviewed_by    uuid REFERENCES users(id),
    created_at     timestamptz NOT NULL DEFAULT now(),
    updated_at     timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE knowledge_chunks (
    id        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    doc_id    uuid NOT NULL REFERENCES knowledge_docs(id) ON DELETE CASCADE,
    seq       int NOT NULL DEFAULT 0,
    lang      text NOT NULL REFERENCES languages(code),
    content   text NOT NULL,
    embedding vector(1024),                       -- điền sau bằng mô hình embedding đa ngôn ngữ
    meta      jsonb NOT NULL DEFAULT '{}',
    UNIQUE (doc_id, seq)
);
CREATE INDEX knowledge_chunks_hnsw ON knowledge_chunks USING hnsw (embedding vector_cosine_ops);

CREATE TABLE chat_sessions (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    trip_id    uuid REFERENCES trips(id) ON DELETE SET NULL,
    summary    text,
    lang       text NOT NULL DEFAULT 'en' REFERENCES languages(code),
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE chat_messages (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    session_id uuid NOT NULL REFERENCES chat_sessions(id) ON DELETE CASCADE,
    role       text NOT NULL CHECK (role IN ('user','assistant','tool','system')),
    content    text,
    tool_calls jsonb,
    tokens     int,
    at         timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX chat_messages_session_idx ON chat_messages(session_id, at);

CREATE TABLE agent_jobs (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id     uuid REFERENCES users(id) ON DELETE SET NULL,
    trip_id     uuid REFERENCES trips(id) ON DELETE SET NULL,
    kind        text NOT NULL CHECK (kind IN ('generate','ai_edit','adapt','chat','rebalance')),
    status      text NOT NULL DEFAULT 'queued' CHECK (status IN ('queued','running','succeeded','failed','cancelled')),
    input       jsonb NOT NULL DEFAULT '{}',
    output      jsonb,
    error       text,
    started_at  timestamptz,
    ended_at    timestamptz,
    cost_tokens int NOT NULL DEFAULT 0,
    cost_usd    numeric(10,4) NOT NULL DEFAULT 0,
    created_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX agent_jobs_user_idx   ON agent_jobs(user_id, created_at DESC);
CREATE INDEX agent_jobs_status_idx ON agent_jobs(status, created_at);

CREATE TABLE agent_steps (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    job_id      uuid NOT NULL REFERENCES agent_jobs(id) ON DELETE CASCADE,
    seq         int NOT NULL,
    agent       text NOT NULL,
    skill       text,
    input       jsonb,
    output      jsonb,
    duration_ms int,
    ok          boolean NOT NULL DEFAULT true,
    at          timestamptz NOT NULL DEFAULT now(),
    UNIQUE (job_id, seq)
);

CREATE TABLE agent_feedback (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    job_id     uuid NOT NULL REFERENCES agent_jobs(id) ON DELETE CASCADE,
    user_id    uuid REFERENCES users(id) ON DELETE SET NULL,
    rating     smallint NOT NULL CHECK (rating IN (-1, 1)),
    comment    text,
    created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE notifications (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    kind       text NOT NULL,                     -- adaptation, event, budget, booking, verification, ...
    payload    jsonb NOT NULL DEFAULT '{}',
    channel    text NOT NULL DEFAULT 'in_app' CHECK (channel IN ('in_app','push','email')),
    read_at    timestamptz,
    sent_at    timestamptz,
    created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX notifications_user_idx ON notifications(user_id, read_at, created_at DESC);

CREATE TABLE admin_audit_log (
    id        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    actor_id  uuid REFERENCES users(id) ON DELETE SET NULL,
    entity    text NOT NULL,
    entity_id uuid,
    action    text NOT NULL,
    before    jsonb,
    after     jsonb,
    at        timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX admin_audit_entity_idx ON admin_audit_log(entity, entity_id, at DESC);

-- =====================================================================
-- 11. Trigger tự cập nhật updated_at
-- =====================================================================
CREATE OR REPLACE FUNCTION set_updated_at() RETURNS trigger AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DO $$
DECLARE t text;
BEGIN
    FOR t IN
        SELECT c.table_name
        FROM information_schema.columns c
        JOIN information_schema.tables tb
          ON tb.table_schema = c.table_schema AND tb.table_name = c.table_name AND tb.table_type = 'BASE TABLE'
        WHERE c.table_schema = 'public' AND c.column_name = 'updated_at'
    LOOP
        EXECUTE format('CREATE TRIGGER trg_%I_updated_at BEFORE UPDATE ON %I
                        FOR EACH ROW EXECUTE FUNCTION set_updated_at()', t, t);
    END LOOP;
END $$;
