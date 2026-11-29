# 07. Danh sách chức năng chưa nối backend (theo dõi tiến độ)

> App Flutter hiện có **giao diện + logic demo chạy offline** cho gần như mọi chức năng, nhưng **xác thực, chat, danh mục, lưu địa điểm và lưu lịch trình của Flutter đã nối API thật**.
> Tài liệu này liệt kê từng chức năng còn là demo, API cần làm, và nơi mock trong code. Làm xong cái nào thì đổi `[ ]` thành `[x]`.
>
> Đặc tả endpoint đầy đủ: [architecture/04-api-spec.md](architecture/04-api-spec.md) · CSDL: [architecture/02-thiet-ke-co-so-du-lieu.md](architecture/02-thiet-ke-co-so-du-lieu.md) · Agent: [architecture/03-kien-truc-agent.md](architecture/03-kien-truc-agent.md)

## Cách nối một chức năng (quy trình chung)
1. Viết endpoint FastAPI ở `backend/app/modules/<module>/` (router + schemas + service + test trong `backend/tests/`).
2. Trong app, viết bản `Api*Repository` dùng `dioProvider` (đã tự gắn token + `Accept-Language` + tự refresh token) rồi đổi provider trong [`app/lib/data/repositories.dart`](../app/lib/data/repositories.dart) từ `Mock*` sang `Api*`.
3. Giữ bản mock làm fallback cho test/offline (`overrideWithValue` trong test).
4. Thêm test live ở `app/test/live/` (chạy với `LIVE_API=...`), rồi tick `[x]` ở đây.

**Ký hiệu cột "Mock ở đâu":** đường dẫn trong `app/lib/`. **Ưu tiên:** P0 = cần cho phần 30%/demo thật · P1 = giai đoạn 2 · P2 = giai đoạn 3.

---

Các thao tác chỉnh lịch, ghi chi tiêu và dùng Hoàn tác được đồng bộ bằng snapshot của chuyến đi. Thuật toán xếp lịch vẫn chạy trong Flutter với danh mục Supabase; pipeline Gemini Planner, phiên bản lịch sử và SSE còn chờ.

## 0. Đã xong (nối API thật)
- [x] Đăng ký email + mật khẩu — `POST /auth/register` (argon2, role tourist/merchant)
- [x] Đăng nhập — `POST /auth/login` (giới hạn 10 lần sai/15 phút)
- [x] Làm mới token (xoay vòng, phát hiện dùng lại token cũ) — `POST /auth/refresh`
- [x] Đăng xuất — `POST /auth/logout`
- [x] Phiên khách — `POST /auth/guest`
- [x] Đăng nhập Google (xác minh ID token phía máy chủ) — `POST /auth/oauth/google` *(cần `GOOGLE_CLIENT_IDS`; mới thử bằng giả lập, chưa thử với Google thật)*
- [x] Hồ sơ — `GET/PATCH /me`
- [x] CSDL 62 bảng + migration + seed 25 địa điểm cho môi trường kiểm thử

---

## 1. Địa điểm, tìm kiếm, feed (F08/F09/F16) — ưu tiên P0
| ☐ | Chức năng trong app | Mock ở đâu | API cần làm | Bảng DB |
|---|---------------------|-----------|-------------|---------|
| [x] | Danh sách feed Explore (lọc chủ đề, gia đình/xe đẩy/trong nhà/đang mở) | `data/repositories.dart` (`MockFeedRepository`), `data/pois.dart` | `GET /pois?type&tags&family_friendly&stroller&indoor&open_now&cursor` | `pois`, `poi_tags`, `poi_amenities`, `poi_hours` |
| [x] | Chi tiết địa điểm (giờ, giá, tiện ích, câu chuyện văn hoá, mẹo) | `data/pois.dart` | `GET /pois/{id}?lang=` | `pois`, `poi_translations`, `poi_prices`, `poi_media` |
| [x] | Tìm kiếm (không phân biệt dấu) | `features/search/search_screen.dart` (lọc cục bộ) | `GET /pois/search?q=` (pg_trgm + unaccent) | `poi_translations` |
| [x] | Địa điểm gần đây / điểm gần bản đồ | — | `GET /pois/nearby?lat&lng&radius&open_now` (PostGIS) | `pois` |
| [ ] | Ảnh địa điểm thật (hiện dùng ảnh trong `assets/`) | `assets/images/` | `GET /pois/{id}/media` + lưu S3/R2 | `poi_media` |
| [ ] | Mở rộng dữ liệu seed lên ~100 địa điểm + xác minh toạ độ/giờ/giá | `backend/db/seed/data.py` | (nhập liệu) | `pois` |
| [ ] | Điểm gia đình/accessibility tính từ dữ liệu thật | `data/pois.dart` (số nhập tay) | tính ở backend (`S-accessibility-score`) | `pois`, `poi_amenities` |

## 2. Đã lưu (Wishlist) — P0
| ☐ | Chức năng | Mock ở đâu | API cần làm | Bảng DB |
|---|-----------|-----------|-------------|---------|
| [x] | Lưu/bỏ lưu địa điểm, danh sách đã lưu | `data/repositories.dart` (`SavedController`, chỉ trong bộ nhớ) | `PUT/DELETE /saved/{slug}`, `GET /saved` | `saved_items`, `collections` |
| [ ] | Ghi sự kiện tương tác feed (xem/lưu/bỏ qua) phục vụ gợi ý & dashboard đối tác | — | `POST /feed/events` | `feed_events` |

## 3. Tạo chuyến đi & lịch trình AI (F01/F02) — P0 (lõi)
| ☐ | Chức năng | Mock ở đâu | API cần làm | Bảng DB / Agent |
|---|-----------|-----------|-------------|-----------------|
| [x] | Lưu chuyến đi (yêu cầu của du khách) | `data/repositories.dart` (`TripsController`) | `GET /trips`, `GET/PUT/DELETE /trips/{id}` lưu snapshot của Flutter | `trips` |
| [ ] | **Sinh lịch trình** (chọn điểm → xếp giờ → tối ưu tuyến → kiểm tra) | `data/trip_engine.dart` (`generateItinerary`) | `POST /trips/{id}/itineraries:generate` → `job_id`; `GET /jobs/{id}/events` (SSE tiến độ) | `itineraries`, `itinerary_days`, `itinerary_items`, `agent_jobs`; **Planner Agent** (`S-search-poi`, `S-score-poi`, `S-route-optimize`, `S-schedule-day`, `S-validate-itinerary`) |
| [ ] | Màn hình "agent đang làm việc" nối với tiến độ thật | `features/trip/trip_wizard_screen.dart` (`_Generating` — 5 bước giả lập theo thời gian) | SSE `GET /jobs/{id}/events` | `agent_jobs`, `agent_steps` |
| [ ] | **Hiểu yêu cầu bằng lời** ("2 người lớn + 1 bé, 3 ngày, 15 triệu…") | `data/nl_parser.dart` (luật regex vi/en) | `POST /trips/parse-request` (LLM, trả `TripRequest` + trường thiếu) | **Orchestrator** `S-parse-request` |
| [ ] | Danh sách & xem lại lịch trình đã lưu, nhiều phiên bản | `TripsController` | `GET /trips/{id}/itineraries`, `GET /itineraries/{id}` | `itineraries.version` |
| [ ] | Ràng buộc cứng xe đẩy/hạn chế vận động khi sinh lịch | `data/trip_engine.dart` (`minAccessWithStroller`) | trong `S-search-poi` (lọc `accessibility_score`) | `pois` |
| [ ] | Giải thích lý do chọn từng điểm theo ngôn ngữ người dùng | `data/trip_engine.dart` (`_reasonFor`, mẫu câu vi/en) | `S-narrate-itinerary` (LLM, đủ 10 ngôn ngữ) | `itinerary_items.reason` |

## 4. Sửa lịch trình (F03) — P0
| ☐ | Chức năng | Mock ở đâu | API cần làm | Ghi chú |
|---|-----------|-----------|-------------|---------|
| [ ] | Thêm điểm vào ngày (từ Explore/Chi tiết/Đã lưu) | `TripsController.addPoi` | `POST /itineraries/{id}/items` | tính lại giờ + chi phí ở server |
| [ ] | Xoá điểm (có Hoàn tác) | `TripsController.removeItem`, `undo` | `DELETE /itineraries/{id}/items/{itemId}` | hoàn tác = khôi phục phiên bản (`POST /itineraries/{id}/versions/{v}:restore`) |
| [ ] | Kéo thả đổi thứ tự | `TripsController.reorder` | `POST /itineraries/{id}:reorder` | |
| [ ] | Ghim điểm (không bị AI đổi) | `TripsController.toggleLock` | `PATCH /itineraries/{id}/items/{itemId}` (`is_locked`) | |
| [ ] | **Nhờ AI thay điểm** ("rẻ hơn", "trong nhà", "ít đi bộ") | `data/trip_engine.dart` (`parseIntent`, `alternativesFor`) | `POST /itineraries/{id}:ai-edit` → 2–3 phương án có chênh lệch | **Planner** `S-find-alternative`, `S-parse-edit-instruction` |
| [ ] | Cảnh báo vượt giờ đóng cửa / chồng giờ | `data/trip_engine.dart` (`warningsFor`) | `S-validate-itinerary` trả `ValidationReport` | |
| [ ] | Nhật ký sửa (học sở thích: xoá điểm → giảm trọng số tag) | — | ghi `itinerary_events` | `itinerary_events`, `tourist_profiles` |

## 5. Thời tiết & sự kiện — thích ứng chủ động (F07) — P0 (điểm nhấn)
| ☐ | Chức năng | Mock ở đâu | API cần làm | Ghi chú |
|---|-----------|-----------|-------------|---------|
| [ ] | Dự báo thời tiết theo ngày trong lịch & ở Home | `data/trip_engine.dart` (`weatherForDate`: số liệu bịa theo ngày) | `GET /trips/{id}/context` (OpenWeather + cache) | `weather_cache` |
| [x] | Lịch sự kiện (cầu Rồng phun lửa T7/CN…) | `data/pois.dart` (`event` gắn tay), `eventFor` | `GET /events?start&end` (RRULE), hiển thị trong thông báo | `events` |
| [ ] | **Đề xuất đổi lịch khi mưa/sự kiện** (Chấp nhận/Giữ nguyên) | `data/trip_engine.dart` (`buildRainProposal`), nút "Demo: giả lập mưa" | `GET /trips/{id}/proposals`, `POST /proposals/{id}:accept|reject` | `adaptation_proposals`; **Weather & Event Agent** |
| [ ] | **Theo dõi nền chủ động** (cron/webhook) + gửi thông báo | — (demo chỉ chạy khi bấm nút) | worker `adaptation.check_trip` mỗi 3h + khi có cảnh báo | queue + scheduler |
| [ ] | Gợi ý thêm sự kiện cuối tuần | `data/trip_engine.dart` (`_eventProposal`) | cùng nhóm `proposals` | |

## 6. Bản đồ & di chuyển (F04) — P0
| ☐ | Chức năng | Mock ở đâu | API cần làm | Ghi chú |
|---|-----------|-----------|-------------|---------|
| [ ] | Thời gian/quãng đường giữa các điểm | `data/trip_engine.dart` (`travelMinutesBetween`: đường chim bay ÷ 28 km/h) | `GET /routes?from&to&mode` (Maps/OSRM) + cache | `route_cache` |
| [ ] | Bản đồ lịch trình (marker, đường nối) | `features/trip/trip_map_screen.dart` (tile OSM trực tiếp từ app, đường nối thẳng) | `GET /itineraries/{id}/map?day=` (GeoJSON, đường đi thật) | cân nhắc nhà cung cấp tile riêng (MapTiler/Goong) thay vì tile OSM công cộng |
| [ ] | Tối ưu thứ tự tuyến (TSP có cửa sổ giờ) | — | `S-route-optimize` (OR-Tools) | |
| [ ] | Dẫn đường | mở Google Maps bằng deep link (đã chạy, không cần API) | — | P2: dẫn đường trong app |

## 7. Ngân sách & hoá đơn (F05/F15)
| ☐ | Chức năng | Mock ở đâu | API cần làm | Ưu tiên |
|---|-----------|-----------|-------------|---------|
| [ ] | Dự toán theo danh mục | `data/trip_engine.dart` (`plannedByCategory`, `costFor`) | `GET /trips/{id}/budget` | P0 |
| [ ] | Ghi chi tiêu, xoá chi tiêu, cảnh báo 80%/100% | `TripsController.addExpense` | `POST /trips/{id}/expenses`, `DELETE …` | P1 |
| [ ] | **Cân bằng ngân sách bằng AI** | `data/trip_engine.dart` (`budgetSwaps`) | `POST /trips/{id}/budget:rebalance` (đề xuất) + `…:apply` | **Budget Agent** — P1 |
| [ ] | **Quét hoá đơn (OCR)** | `features/budget/budget_screen.dart` (`_scan`: điền sẵn số liệu mẫu) | `POST /trips/{id}/expenses:scan` (ảnh → nháp) | P2 |
| [ ] | Đa tiền tệ (hiển thị USD/KRW…) | — (chỉ VND) | `GET /fx-rates` | `fx_rates` — P1 |
| [ ] | Giá thật lấy từ đối tác/ admin thay vì số ước tính | `data/pois.dart` (`costPerPerson`, `ticket`) | `poi_prices` | `poi_prices.source` — P0 |

## 8. Đặt vé & thanh toán (F14) — P1–P2
| ☐ | Chức năng | Mock ở đâu | API cần làm | Bảng DB |
|---|-----------|-----------|-------------|---------|
| [ ] | Xem số chỗ còn theo ngày/giờ | `features/booking/booking_screen.dart` (`seatsLeft`: công thức giả) | `GET /pois/{id}/availability?date` | `ticket_types`, `inventory_slots` |
| [ ] | Giữ chỗ 10–15 phút (trừ tồn nguyên tử) | — | `POST /bookings` (hold, Idempotency-Key) | `bookings`, `booking_items` |
| [ ] | **Thanh toán thật** (hiện chỉ giả lập, không thu tiền) | `_PaymentSheet` | `POST /bookings/{id}:pay` + `POST /payments/webhook` (VNPay/MoMo/PayOS, Stripe) | `payments` |
| [ ] | Vé QR ký số, quét tại cổng | `features/booking/ticket_screen.dart` (mã `DNTRIP-…` tự sinh, **không có giá trị**) | mã JWT/HMAC ký ở server; `POST /merchant/bookings:check-in` | `bookings.qr_token` |
| [ ] | Huỷ/đổi/hoàn vé theo chính sách | — | `POST /bookings/{id}:cancel` | `refunds` |
| [ ] | Ví vé của tôi | `data/repositories.dart` (`WalletController`) | `GET /bookings` | `bookings` |
| [ ] | Gửi vé qua email | — | email provider | P2 |

## 9. Voucher & ưu đãi (F12) — P2
| ☐ | Chức năng | Mock ở đâu | API cần làm | Bảng DB |
|---|-----------|-----------|-------------|---------|
| [ ] | Nhận voucher ở trang địa điểm | `WalletController.claimVoucher`, `data/pois.dart` (`voucher`) | `GET /pois/{id}/vouchers`, `POST /vouchers/{id}:claim` | `vouchers`, `voucher_claims` |
| [ ] | Merchant tạo/quản lý voucher, quét mã dùng | — (chưa có UI) | `CRUD /merchant/vouchers`, `POST /merchant/vouchers:redeem` | `voucher_redemptions` |
| [ ] | **Gợi ý voucher theo vị trí/giờ** | — | **Merchant Matching Agent** `S-merchant-match` | |

## 10. Trợ lý AI & hướng dẫn viên văn hoá (F06)
| ☐ | Chức năng | Mock ở đâu | API cần làm | Ưu tiên |
|---|-----------|-----------|-------------|---------|
| [x] | **Chat hỏi đáp qua Gemini** | Hướng dẫn viên gọi FastAPI và tra tri thức từ PostgreSQL | `POST /chat` trả JSON; SSE còn chờ | P0 |
| [ ] | Kho tri thức văn hoá + embedding đa ngôn ngữ | `backend/db/seed/data.py` (6 chủ đề, chưa có embedding) | tạo embedding, `knowledge_chunks` | P0 |
| [ ] | Câu chuyện/mẹo theo địa điểm đủ 10 ngôn ngữ | `data/pois.dart` (chỉ vi/en) | `GET /pois/{id}/guide?lang=` + dịch máy có cache | P1 |
| [ ] | **Audio guide** (đọc to) | `features/poi/poi_detail_screen.dart` (`_CultureCard`: thanh tiến độ giả, **không có âm thanh**) | `POST /tts` | P1; tự phát khi đến gần (geofence) — P2 |
| [ ] | Nhập/trả lời bằng giọng nói | — | STT/TTS | P1 |
| [ ] | Lưu lịch sử hội thoại | — (mất khi đóng màn) | `GET /chat/sessions` | `chat_sessions`, `chat_messages` |

## 11. Thông báo
| ☐ | Chức năng | Mock ở đâu | API cần làm | Ưu tiên |
|---|-----------|-----------|-------------|---------|
| [ ] | Danh sách thông báo (đề xuất AI, sự kiện, ưu đãi) | `data/repositories.dart` (`notificationsProvider`: suy ra từ trạng thái app + 2 tin tĩnh) | `GET /notifications`, `POST /notifications/{id}:read` | P1 |
| [ ] | Đẩy thông báo ra điện thoại (FCM) | — | đăng ký token thiết bị + gửi từ worker | P1 |

## 12. Cổng đối tác — Merchant Portal (F09/F10/F11/F18)
| ☐ | Chức năng | Mock ở đâu | API cần làm | Bảng DB |
|---|-----------|-----------|-------------|---------|
| [ ] | Đăng ký đối tác (tạo hồ sơ doanh nghiệp) | role `merchant` đã lưu ở `users`; **chưa tạo `merchants`** | `POST /merchant/register` | `merchants` |
| [ ] | Tạo/sửa địa điểm (tên, loại, giờ, giá, tiện ích, mô tả) | `data/merchant_store.dart` (`MerchantPlacesController`, trong bộ nhớ) | `CRUD /merchant/pois`, `POST …:submit` | `pois`, `poi_hours`, `poi_prices`, `poi_amenities` |
| [ ] | Tải ảnh/video thật | form chỉ cho chọn ảnh mẫu | `POST /merchant/pois/{id}/media` (+ S3/R2, xử lý ảnh) | `poi_media` |
| [ ] | Cập nhật nhanh "tạm đóng/hết chỗ" | — | `PATCH /merchant/pois/{id}/status-now` | |
| [ ] | Gửi hồ sơ xác thực + huy hiệu "Địa phương uy tín" | UI chỉ hiển thị trạng thái mẫu | `POST /merchant/verification` (upload giấy tờ) | `merchant_verifications`, `verification_documents` |
| [ ] | **Dashboard thống kê thật** (hiển thị→xem→lưu→thêm vào lịch) | `features/merchant/merchant_overview.dart` (số liệu mẫu) | `GET /merchant/pois/{id}/stats`; job tổng hợp từ `feed_events` | `poi_stats_daily` — P1 |
| [ ] | Gợi ý cải thiện từ AI | văn bản tĩnh | `S-merchant-insights` | P1 |
| [ ] | Quảng bá có nhãn "Được tài trợ" | — (chưa có UI chọn gói) | `CRUD /merchant/campaigns`, boost có trần trong `S-score-poi` | `campaigns` — P1 |
| [ ] | Địa điểm đã duyệt hiện sang phía du khách | `registerExtraPoi` (đăng ký trong bộ nhớ) | tự có khi `GET /pois` lọc `status='approved'` | |

## 12b. Cổng quản trị — Admin Portal (F13) — **chưa có giao diện**
| ☐ | Chức năng | API cần làm |
|---|-----------|-------------|
| [ ] | Hàng chờ duyệt địa điểm/đối tác (nút "Demo: giả lập admin duyệt" ở Merchant là thay thế tạm) | `GET /admin/pois?status=pending`, `POST /admin/pois/{id}:approve|reject` |
| [ ] | Xét duyệt hồ sơ xác thực | `GET /admin/verifications`, `POST …:approve|reject` |
| [ ] | Nhập sự kiện/lễ hội (có lặp), kho tri thức, danh mục tag | `CRUD /admin/events|knowledge|tags` |
| [ ] | Quản lý người dùng, khoá/mở khoá, phân quyền admin | `/admin/users` |
| [ ] | Giám sát agent (log từng bước, chi phí token, phản hồi 👍/👎) | `GET /admin/agent-logs` |
| [ ] | Thống kê hệ thống, nhật ký kiểm toán | `/admin/stats`, `/admin/audit-log` |

## 13. Tài khoản & nền tảng (F17)
| ☐ | Chức năng | Hiện trạng | API cần làm |
|---|-----------|-----------|-------------|
| [ ] | Quên mật khẩu / đặt lại | **đã bỏ nút** vì chưa có API | `POST /auth/forgot-password`, `POST /auth/reset-password` + email |
| [ ] | Xác minh email | chưa có | `POST /auth/verify-email` |
| [ ] | Nâng cấp tài khoản khách → tài khoản thật (giữ lịch đã tạo) | chưa có | `POST /auth/guest:upgrade` |
| [ ] | Đăng nhập Apple | **đã gỡ nút** (cần tài khoản Apple Developer) | `POST /auth/oauth/apple` |
| [ ] | Xoá tài khoản / xuất dữ liệu cá nhân | chưa có | `DELETE /me`, `GET /me/export` |
| [ ] | Đồng ý quyền riêng tư (vị trí, thông báo, lưu ảnh hoá đơn) | chưa có | `PUT /me/consents` |
| [ ] | Đồng bộ ngôn ngữ ưa thích lên server | app chỉ lưu cục bộ | `PATCH /me` (đã có API, app chưa gọi) |
| [ ] | Giới hạn đăng nhập dùng Redis (hiện trong bộ nhớ 1 tiến trình) | `backend/app/core/ratelimit.py` | chuyển sang Redis khi chạy nhiều worker |
| [ ] | Bản dịch người bản ngữ rà soát (ko/zh/ja/ru/fr/de/es/th) | dịch máy | — (nội dung) |

## 14. Hạ tầng
| ☐ | Hạng mục | Ghi chú |
|---|----------|---------|
| [ ] | Agent Service + Gemini API | Đã có Gemini CLI và endpoint `POST /api/v1/chat` cho Hướng dẫn viên. Tích hợp vào màn hình lịch trình còn chờ. |
| [ ] | Worker + hàng đợi (Celery/ARQ + Redis), scheduler | cho sinh lịch, thích ứng chủ động, tổng hợp thống kê |
| [ ] | Lưu trữ ảnh (S3/R2) | `poi_media`, hoá đơn, giấy tờ xác thực |
| [ ] | Triển khai thật (HTTPS, tên miền) | cần HTTPS để Google đăng nhập chạy trên điện thoại; hiện chạy `http://IP:cổng` |
| [ ] | Bộ đánh giá agent trong CI (0 địa điểm bịa, 0 vi phạm giờ mở cửa) | xem `03-kien-truc-agent.md` mục 9 |
| [ ] | Ảnh có bản quyền (hiện là ảnh xem thử từ Wikimedia + ảnh banner chưa xác nhận giấy phép) | xem `app/assets/images/CREDITS.md` |

---

## Thứ tự đề xuất để nối (theo giá trị demo)
1. **POI + tìm kiếm + feed** (mục 1, 2) — nền cho mọi thứ khác, không cần LLM.
2. **Trips + sinh lịch + SSE** (mục 3) — thay `trip_engine.dart` bằng Planner Agent; giữ nguyên logic hiện tại làm skill xác định.
3. **Sửa lịch** (mục 4) — gần như chuyển các hàm trong `trip_engine.dart` thành endpoint.
4. **Thời tiết & sự kiện + đề xuất chủ động** (mục 5) — điểm khác biệt của dự án.
5. Bản đồ/ngân sách (6, 7) → chat RAG (10) → merchant + admin (12) → đặt vé (8).

> Logic mô phỏng trong `trip_engine.dart`, `nl_parser.dart`, `guide_knowledge.dart` đã có **test** (`app/test/engine_test.dart`, 25 test) — khi chuyển sang backend có thể dùng chính các kịch bản này làm bộ kiểm thử hành vi cho agent.
