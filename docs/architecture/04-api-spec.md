# Danh sách API chính (REST + SSE)

Base: `/api/v1` · JSON · Auth: `Authorization: Bearer <JWT>` · Lỗi chuẩn: `{ "error": { "code", "message", "details" } }` · Phân trang: `cursor`/`limit`. Ngôn ngữ: header `Accept-Language` hoặc `?lang=`.

| Nhóm | Method & Path | Mô tả | Role | Phase |
|------|---------------|-------|------|-------|
| Auth | `POST /auth/register` `login` `refresh` `logout` · `POST /auth/oauth/{provider}` · `POST /auth/guest` | Xác thực | public | P0 |
| User | `GET/PATCH/DELETE /me` · `GET /me/export` · `PUT /me/consents` | Hồ sơ, quyền riêng tư | any | P0 |
| Trip | `POST /trips` · `GET /trips` · `GET/PATCH/DELETE /trips/{id}` · `POST /trips/parse-request` | Chuyến đi, NL→TripRequest | tourist | P0 |
| Itinerary | `POST /trips/{id}/itineraries:generate` → `{job_id}` · `GET /itineraries/{id}` · `GET /trips/{id}/itineraries` | Sinh/xem lịch | tourist | P0 |
| Edit | `POST /itineraries/{id}/items` · `PATCH/DELETE /itineraries/{id}/items/{itemId}` · `POST …:reorder` · `POST …:ai-edit` · `POST …/versions/{v}:restore` | Sửa lịch | tourist | P0 |
| Job | `GET /jobs/{id}` · `GET /jobs/{id}/events` (SSE) | Tiến độ tác vụ agent | tourist | P0 |
| Map | `GET /itineraries/{id}/map` · `GET /routes` · `GET /pois/nearby` | Bản đồ, định tuyến | tourist | P0 |
| POI | `GET /pois` · `GET /pois/{id}` · `GET /pois/{id}/guide` | Tìm, xem POI | public | P0 |
| Context | `GET /trips/{id}/context` · `GET /trips/{id}/proposals` · `POST /proposals/{id}:accept\|reject` · `GET /events` | Thời tiết/sự kiện/đề xuất | tourist | P0 |
| Budget | `GET /trips/{id}/budget` · `POST /trips/{id}/expenses` · `POST …/budget:rebalance` · `POST /trips/{id}/expenses:scan` | Ngân sách | tourist | P0/P1/P2 |
| Chat | `POST /chat` (SSE) · `GET /chat/sessions` | Trợ lý AI | tourist | P0 |
| Feed | `GET /feed` · `POST /feed/events` · `POST/DELETE /saved` · `GET /collections` · `POST /itineraries/{id}/items:from-saved` | Feed & lưu | tourist | P0 |
| Merchant | `POST /merchant/register` · `CRUD /merchant/pois` · `POST …:submit` · `POST …/media` · `PATCH …/status-now` · `POST /merchant/verification` | Đối tác | merchant | P0 |
| Merchant+ | `GET /merchant/pois/{id}/stats` · `CRUD /merchant/vouchers` · `CRUD /merchant/campaigns` · `POST /merchant/bookings:check-in` | Thống kê, ưu đãi, vé | merchant | P1/P2 |
| Voucher | `GET /pois/{id}/vouchers` · `POST /vouchers/{id}:claim` | Voucher | tourist | P2 |
| Booking | `GET /pois/{id}/availability` · `POST /bookings` · `POST /bookings/{id}:pay` · `POST /bookings/{id}:cancel` · `POST /payments/webhook` | Đặt vé | tourist | P1/P2 |
| Admin | `/admin/users` · `/admin/pois` · `/admin/verifications` · `/admin/events` · `/admin/knowledge` · `/admin/tags` · `/admin/stats` · `/admin/agent-logs` · `/admin/audit-log` · `/admin/campaigns` | Quản trị | admin | P0/P1 |

## Mẫu: `TripRequest`
```json
{
  "destination": "danang",
  "start_date": "2026-12-05", "end_date": "2026-12-08",
  "arrival_at": "2026-12-05T10:30", "departure_at": "2026-12-08T18:00",
  "adults": 2, "children": [{"age": 2}],
  "budget_total": 20000000, "currency": "VND",
  "interests": {"food": 5, "beach": 4, "culture": 3},
  "pace": "relaxed", "transport": "taxi",
  "must_visit": [], "must_avoid": [], "dietary": [],
  "lodging_area": "my_khe", "language": "en"
}
```

## Mẫu: `Itinerary` (rút gọn)
```json
{
  "id": "…", "version": 1, "total_cost_est": 18400000,
  "days": [{
    "date": "2026-12-05", "theme": "Biển & hải sản",
    "weather_snapshot": {"summary": "Nắng nhẹ", "pop": 0.1},
    "items": [{
      "poi_id": "…", "type": "visit", "start_time": "15:30", "end_time": "17:30",
      "cost_est": {"min": 0, "max": 0},
      "travel_from_prev": {"mode": "taxi", "distance_m": 4200, "duration_min": 14, "estimated": false},
      "reason": "Hợp sở thích biển; bãi cát mịn, phù hợp bé nhỏ", "is_locked": false
    }]
  }]
}
```

## SSE `GET /jobs/{id}/events`
`event: progress` `data: {"step":"optimizing_route","pct":60}` · `event: partial` (lịch từng ngày) · `event: done` `{"itinerary_id"}` · `event: error`.

## Quy ước chung
Idempotency-Key cho `POST` tạo đặt vé/thanh toán · Rate limit trả `429` + `Retry-After` · OpenAPI sinh tự động & publish ở `/docs`.
