# Backend — DanangTrip AI

Hiện mới có **tầng cơ sở dữ liệu**: PostgreSQL 16 + PostGIS + pgvector, migration Alembic, dữ liệu seed.
API FastAPI và agent sẽ được thêm tiếp (xem `../docs/`).

## Chạy nhanh
```bash
# từ thư mục gốc dự án
cp .env.example .env              # tùy chọn; có giá trị mặc định
docker compose up -d --wait db    # Postgres (cổng 5433) + Redis (6379 : docker compose up -d redis)

cd backend
python3 -m venv .venv && .venv/bin/pip install -r requirements.txt
.venv/bin/alembic upgrade head    # tạo schema (62 bảng)
.venv/bin/python db/seed/seed.py  # nạp dữ liệu mẫu (idempotent)
```
Kết nối: `postgresql://danangtrip:danangtrip@localhost:5433/danangtrip` (đổi bằng biến `DATABASE_URL`).
Cổng mặc định là **5433** để không đụng Postgres cài sẵn trên máy (5432).

Làm lại từ đầu: `.venv/bin/alembic downgrade base && .venv/bin/alembic upgrade head && .venv/bin/python db/seed/seed.py`

## Cấu trúc
```
backend/
├─ db/
│  ├─ Dockerfile        # pgvector/pgvector:pg16 + postgis (apt)
│  ├─ schema.sql        # toàn bộ schema (nguồn chân lý của migration 0001)
│  └─ seed/             # data.py (dữ liệu) + seed.py (nạp)
├─ alembic/             # env.py + versions/0001_initial_schema.py (chạy schema.sql)
└─ requirements.txt
```

## Quy ước schema
- Khóa chính `uuid` (`gen_random_uuid()`); enum = `text` + `CHECK` (dễ đổi); tiền = `bigint` VND.
- `updated_at` tự cập nhật bằng trigger `set_updated_at()`.
- Địa lý: `geography(Point,4326)` + GiST; vector: `vector(1024)` + HNSW (cột embedding đang `NULL`, sẽ điền bằng mô hình embedding đa ngôn ngữ).
- Giờ mở cửa: `poi_hours.weekday` 0 = Chủ nhật … 6 = Thứ Bảy.
- Thay đổi schema sau này: **tạo migration mới** (`alembic revision -m "..."`), không sửa 0001 khi đã có người dùng DB.

## Dữ liệu seed (quan trọng)
20 POI, 2 sự kiện lặp (cầu Rồng phun lửa T7/CN, chợ đêm Sơn Trà), 6 chủ đề văn hóa (vi/en), 22 tag, 10 ngôn ngữ.
**Toạ độ, giờ mở cửa, giá là gần đúng** — mọi POI có `attributes.data_quality = "seed_unverified"`.
Cần đối chiếu thực tế trước khi dùng cho demo công khai.
