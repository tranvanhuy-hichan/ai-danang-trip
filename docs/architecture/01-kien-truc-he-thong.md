# Kiến trúc hệ thống

> Các lựa chọn công nghệ là **đề xuất (Giả định)**, đã cân nhắc theo: nhóm 3 người, thời gian ngắn, cần demo ổn định, dễ mở rộng.

## 1. Nguyên tắc
1. **Modular monolith trước, tách service sau** — 1 backend, chia module rõ ràng (ranh giới theo domain); chỉ tách *Agent Service* (vì khác runtime/scale).
2. **AI là một thành phần có kiểm soát**: LLM suy luận & diễn giải; *dữ liệu và ràng buộc do hệ thống xác định* (DB + validator).
3. **Provider-agnostic**: Maps, Weather, LLM, Payment đều sau interface/adapter → thay được, mock được khi demo.
4. **Degrade gracefully**: lỗi dịch vụ ngoài → dùng cache/ước lượng, không chết cả luồng.
5. **Multi-destination ready**: mọi bảng địa lý có `destination_id`.

## 2. Sơ đồ tổng thể
```
┌────────────────────────── Clients ──────────────────────────┐
│ Tourist App (Flutter)  │ Merchant Portal │ Admin Portal │   (Flutter: 1 codebase, 3 target — mobile + web)
└───────────────┬──────────────────────────────────────────────┘
                │ HTTPS (REST + SSE)
        ┌───────▼────────┐
        │  API Gateway   │  (Nginx/Cloudflare; rate limit, TLS)
        └───────┬────────┘
   ┌────────────▼─────────────────────────────────────────────┐
   │              Core Backend (modular monolith)             │
   │ auth │ users │ trips │ itineraries │ poi │ feed │ budget │
   │ merchant │ events │ booking │ voucher │ admin │ notif    │
   │            + Domain Services: Routing, Weather, Cost     │
   └──────┬──────────────┬────────────────┬──────────────┬────┘
          │              │                │              │
   ┌──────▼─────┐  ┌─────▼──────┐  ┌──────▼─────┐  ┌─────▼────────┐
   │PostgreSQL  │  │ Redis      │  │ Object     │  │ Job Queue    │
   │+PostGIS    │  │ cache/lock │  │ Storage    │  │ (BullMQ/     │
   │+pgvector   │  │ rate limit │  │ (S3/R2)    │  │  Celery/RQ)  │
   └────────────┘  └────────────┘  └────────────┘  └─────┬────────┘
                                                         │
                    ┌────────────────────────────────────▼─────────┐
                    │ Agent Service (OpenClaw runtime)             │
                    │ Orchestrator → Planner/Budget/Weather&Event/ │
                    │ Cultural/Merchant-Match agents + Skills/Tools│
                    └───────┬────────────────────────┬─────────────┘
                            │ tool calls (HTTP/MCP)  │ LLM API
                ┌───────────▼─────────┐        ┌─────▼──────┐
                │ Core Backend Tools  │        │ LLM provider│
                │ (POI search, route, │        │ (Claude…)  │
                │ weather, events…)   │        └────────────┘
                └─────────────────────┘
   Ngoài: Maps/Routing · Weather API · Payment · Email/Push · OCR/Vision
```

## 3. Công nghệ đề xuất
| Lớp | Chọn | Lý do |
|-----|------|-------|
| App (**đã chốt**) | **Flutter (Dart)**: app du khách Android/iOS; Merchant & Admin Portal dùng **Flutter Web** (cùng codebase, chung package `core`). State: Riverpod; routing: go_router; HTTP: dio + client sinh từ OpenAPI; bản đồ: `flutter_map`/`maplibre_gl`; i18n: `flutter_localizations` + ARB; SSE: `dio` stream; push: FCM; ảnh: `image_picker`; QR: `mobile_scanner`/`qr_flutter` | Một codebase cho mobile + web; UI mượt; phù hợp demo trên điện thoại |
| Backend (**đã chốt**) | **Python 3.12 + FastAPI** (async), Pydantic v2, SQLAlchemy 2 + Alembic, asyncpg, Celery/ARQ + Redis cho job nền, APScheduler cho cron | Cùng ngôn ngữ với OpenClaw/LLM SDK và OR-Tools → không cần service riêng cho solver; OpenAPI tự sinh cho Flutter |
| Agent | **OpenClaw** (runtime agent + skills) gọi LLM | Theo yêu cầu đề bài; skill = đơn vị khả năng có thể kiểm thử |
| Solver tuyến | Google **OR-Tools** (TSP-TW) chạy trực tiếp trong backend Python (worker) | Tối ưu tuyến xác định, không phụ thuộc LLM |
| DB | **PostgreSQL 16 + PostGIS + pgvector** | Quan hệ + địa lý + vector RAG trong 1 hệ |
| Cache/Queue | Redis (+ BullMQ/Celery) | Cache route/weather, lock đặt vé, job nền |
| Lưu trữ | S3-compatible (Cloudflare R2/MinIO) | Ảnh/video/hóa đơn |
| Bản đồ | MapLibre + tile (MapTiler/Goong/OSM); routing OSRM/Goong/Google | Chi phí thấp; bọc `RoutingProvider` |
| Thời tiết | OpenWeather / WeatherAPI | Dự báo theo giờ |
| Thanh toán | Sandbox VNPay/PayOS + Stripe (P2) | |
| Quan sát | OpenTelemetry + Grafana/Sentry; log prompt/tool riêng | Giám sát AI |
| Triển khai | Docker Compose (dev/demo) → VPS/Cloud Run/Fly.io (CI/CD GitHub Actions) | Đơn giản, demo ổn định |

## 3b. Cấu trúc repo (monorepo)
```
devfest-danang-trip-ai/
├─ docs/
├─ backend/                  # Python / FastAPI
│  ├─ app/
│  │  ├─ main.py
│  │  ├─ core/               # config, security, db, deps
│  │  ├─ modules/            # auth, users, trips, itineraries, poi, merchant, feed,
│  │  │                      # budget, context, booking, voucher, admin, notification
│  │  │   └─ <module>/       # router.py, schemas.py, models.py, service.py
│  │  ├─ providers/          # llm, routing, weather, payment (interface + real + mock)
│  │  ├─ agents/             # OpenClaw: orchestrator, planner, budget, ctx, cultural, match
│  │  │   └─ skills/         # mỗi skill 1 file, có schema vào/ra
│  │  ├─ workers/            # celery/arq tasks, scheduler (adapt_check)
│  │  └─ tests/ (unit, integration, agent_eval)
│  ├─ alembic/  ├─ db/seed/  └─ pyproject.toml
├─ app/                      # Flutter (mobile + web)
│  ├─ lib/
│  │  ├─ core/               # api client (từ OpenAPI), auth, theme, l10n, router
│  │  ├─ features/           # onboarding, trip_wizard, itinerary, map, budget,
│  │  │                      # chat, feed, saved, merchant/, admin/
│  │  └─ shared/             # widgets, models
│  └─ pubspec.yaml
├─ docker-compose.yml        # postgres+postgis+pgvector, redis, backend, worker
└─ .env.example
```
Hợp đồng FE–BE: backend xuất `openapi.json` → sinh client Dart (`openapi-generator` / `swagger_parser`) để tránh lệch kiểu.

## 4. Module backend & trách nhiệm
| Module | Trách nhiệm | Tài liệu |
|--------|-------------|----------|
| `auth`, `users` | Đăng nhập, RBAC, hồ sơ, consent | F17 |
| `trips`, `itineraries` | Chuyến đi, lịch, phiên bản, sự kiện sửa | F01–F03 |
| `poi`, `merchant`, `verification` | POI, đối tác, duyệt | F09, F10 |
| `routing` | Adapter bản đồ, `route_cache`, ma trận khoảng cách | F04 |
| `budget` | Dự toán, chi tiêu, tỉ giá | F05, F15 |
| `context` (`weather`,`events`) | Thời tiết, sự kiện, xung đột, đề xuất | F07 |
| `feed`, `content` | Feed, lưu, bài văn hóa, knowledge | F06, F08 |
| `booking`, `payment`, `voucher`, `campaign` | Đặt vé, thanh toán, voucher, quảng bá | F12, F14, F18 |
| `notification` | In-app/push/email | F07 |
| `admin`, `audit` | Cổng quản trị, nhật ký | F13 |
| `agent-gateway` | Gọi Agent Service, quản lý job, SSE, **công cụ (tool endpoints) cấp cho agent** | Kiến trúc agent |

## 5. Luồng chính: sinh lịch trình (async + streaming)
1. FE `POST /trips/{id}/itineraries:generate` → Backend tạo `agent_job(status=queued)`, trả `job_id`.
2. Worker gọi **Agent Service** (`run(orchestrator, trip_request, user_memory)`).
3. Orchestrator gọi các **tool** qua Backend (xác thực bằng token dịch vụ, phạm vi theo `user_id`):
   `search_poi` → `score_poi` → `route_matrix` → `solve_route` → `estimate_cost` → `get_weather`/`get_events` → `validate`.
4. Tiến độ phát SSE (`GET /jobs/{id}/events`); kết quả ghi `itineraries` (version mới).
5. FE nhận `done` → hiển thị; lỗi → thông báo + lịch ở dạng nháp nếu có.

## 6. Luồng chủ động (proactive)
`Scheduler (cron/queue)` → job `adaptation.check_trip` cho các chuyến `upcoming/active` → Weather&Event Agent so sánh ngữ cảnh → tạo `adaptation_proposals` + `notifications` → người dùng xác nhận trên UI → Backend áp dụng diff (qua cùng validator).

## 7. Bảo mật
- TLS toàn phần; JWT ngắn hạn + refresh xoay vòng; CSRF với cookie; CORS chặt.
- **Phân quyền ở tầng service** (ownership), không chỉ route guard.
- Tool endpoints cho agent: token dịch vụ riêng, **scope theo user & whitelist hành động**; agent **không có quyền ghi trực tiếp DB** — chỉ qua API có validator.
- **Chống prompt injection**: nội dung do người dùng/merchant nhập (mô tả POI, review) được coi là *dữ liệu*, đặt trong khối ngữ cảnh gắn nhãn, không thực thi chỉ thị bên trong; output agent qua schema validation (JSON schema/zod).
- Hành động nhạy cảm (thanh toán, xóa, gửi thông báo hàng loạt) **luôn cần người dùng xác nhận**.
- Upload: kiểm MIME/kích thước, quét, ảnh xử lý lại (strip EXIF GPS).
- PII: mã hóa trường nhạy cảm; scrubbing trước khi gửi LLM; log che dữ liệu cá nhân.
- Rate limit theo IP/user; hạn mức token LLM theo user/ngày.

## 8. Hiệu năng & chi phí
- Cache: route theo cặp, thời tiết theo ô lưới/giờ, dịch nội dung theo `(id,lang)`, kết quả `search_poi` ngắn hạn.
- LLM: model nhỏ cho parse/phân loại; model lớn chỉ cho narration/lập luận phức tạp; prompt caching; giới hạn token output; theo dõi chi phí/phiên.
- Index: GiST (PostGIS), GIN (tags/JSONB), HNSW (pgvector), btree theo khóa tìm kiếm.
- Mục tiêu: API p95 < 300 ms (không LLM); sinh lịch 3 ngày p95 < 30 s.

## 9. Triển khai & môi trường
`local (docker compose)` → `staging` → `prod/demo`. Seed dữ liệu bằng script `db/seed/*`. Feature flags cho tính năng P1/P2. Có **chế độ mock** (weather/maps/LLM ghi sẵn) để demo không phụ thuộc mạng.

## 10. Kiểm thử
- Unit (scoring, cost, validator) · Integration (API + DB) · **Evaluation set cho agent** (≥ 20 kịch bản `TripRequest` → kiểm tra bất biến: không bịa POI, đúng giờ mở cửa, trong ngân sách) · E2E (Playwright) cho luồng demo.
