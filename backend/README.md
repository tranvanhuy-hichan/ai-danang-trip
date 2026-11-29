# Backend — DanangTrip AI

Backend gồm PostgreSQL 16 + PostGIS + pgvector, API FastAPI cho tài khoản và trợ lý du lịch Gemini qua CLI hoặc API chat.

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

## PostgreSQL qua pooler Supabase

Đặt `DATABASE_URL` trỏ tới transaction pooler (cổng 6543), `DIRECT_URL` trỏ tới session pooler (cổng 5432), và `AGENT_DATABASE_URL` trỏ tới session pooler bằng role `agent_ro`. Dùng `postgresql+psycopg://` cho hai URL SQLAlchemy và `postgresql://` cho URL công cụ Gemini. Bật TLS với `sslmode=require`. Tham số `pgbouncer=true` không dùng với psycopg; backend đã tắt prepared statements khi kết nối cổng 6543. Alembic dùng `DIRECT_URL` khi có cấu hình.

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

## Gemini CLI

Sau khi tạo virtualenv, chạy migration và nạp dữ liệu mẫu theo mục trên:

1. Từ thư mục gốc, cài thêm phụ thuộc bằng `backend/.venv/bin/pip install -r backend/agent_mcp/requirements.txt`.
2. Điền `GEMINI_API_KEY` trong `.env` ở thư mục gốc. Mặc định dùng `gemini-3.6-flash`; có thể đổi qua `GEMINI_MODEL`. Cấu hình `AGENT_DATABASE_URL` nếu đổi cổng hoặc mật khẩu role `agent_ro`.
3. Chạy `make agent-setup` để kiểm tra cấu hình cục bộ, rồi chạy `make agent-ask Q="Gợi ý quán cà phê gần cầu Rồng"`.

`make agent-chat` giữ ngữ cảnh trong phiên terminal để hỏi tiếp hoặc đề xuất sửa lịch. Gemini nhận câu hỏi cùng kết quả tra cứu cần thiết; công cụ chạy trong tiến trình Python bằng role PostgreSQL chỉ đọc. Có thể dùng `make agent-test` để kiểm tra công cụ với DB đã seed mà không gọi Gemini. Màn hình Hướng dẫn viên của Flutter gọi `POST /api/v1/chat` với phiên khách hoặc đăng nhập hợp lệ. Các màn hình lịch trình vẫn dùng dữ liệu mẫu.
