# Kiến trúc Agent (OpenClaw)

> **Quyết định:** dùng **OpenClaw** (chạy sẵn trên máy, gateway cục bộ) làm runtime agent. Agent `danangtrip` có workspace ở `backend/agent_workspace/` (AGENTS.md, SOUL.md, skills); công cụ truy cập dữ liệu là **MCP server chỉ đọc** `backend/agent_mcp/` (role DB `agent_ro` + schema `agent`). Dữ liệu riêng của người dùng sẽ đi qua API backend có xác thực, không qua MCP. Tài liệu này mô tả *thiết kế logic*; tên skill `S-*` ánh xạ sang tool MCP: `search_pois`, `get_poi`, `get_events`, `search_knowledge`, `estimate_travel`, `db_query`.

## 1. Nguyên tắc thiết kế agent
1. **Grounded:** agent chỉ thao tác trên dữ liệu lấy từ tool (POI thật, giờ thật). Không có "địa điểm do LLM nghĩ ra".
2. **Tách "suy luận" và "tính toán"**: LLM hiểu ý + lập kế hoạch + diễn giải; **chấm điểm, tối ưu tuyến, tính tiền, kiểm tra ràng buộc là code xác định** (skill dạng tool).
3. **Structured I/O:** mọi skill có JSON Schema vào/ra; output agent qua validator.
4. **Human-in-the-loop:** thay đổi lịch/chi tiền/thông báo lớn cần xác nhận; agent đề xuất `diff`.
5. **Chủ động nhưng có phanh:** proactive chạy bởi scheduler, giới hạn tần suất, chỉ *đề xuất*.
6. **Quan sát được:** mọi bước ghi `agent_steps` (agent, skill, input/output, thời gian, token).

## 2. Bản đồ agent
```
                      ┌────────────────────────┐
   User / Scheduler → │   Orchestrator Agent   │ ← Memory (ngắn hạn: phiên; dài hạn: profile)
                      └─┬──────┬──────┬──────┬─┘
        ┌───────────────┘      │      │      └────────────────┐
┌───────▼────────┐ ┌───────────▼┐ ┌───▼─────────────┐ ┌───────▼────────┐ ┌──────────────────┐
│ Itinerary      │ │ Budget     │ │ Weather & Event │ │ Cultural Guide │ │ Merchant Matching│
│ Planner Agent  │ │ Agent      │ │ Agent           │ │ Agent          │ │ Agent            │
└───────┬────────┘ └─────┬──────┘ └────────┬────────┘ └───────┬────────┘ └────────┬─────────┘
        └────────────────┴─────── Skills / Tools (HTTP tới Core Backend) ──────────┘
```

## 3. Đặc tả từng agent

### A-ORCH — Orchestrator Agent
- **Vai trò:** hiểu ý định (intent), chia nhỏ tác vụ, điều phối, hợp nhất kết quả, giữ ngữ cảnh & ngôn ngữ.
- **Intent:** `create_trip`, `edit_itinerary`, `ask_culture`, `budget_query`, `adapt_check`, `book_ticket`, `smalltalk/out_of_scope`.
- **Skills:** `S-parse-request`, `S-parse-edit-instruction`, `S-profile-memory`, `S-summarize-context`, `S-route-intent`.
- **Ra quyết định:** gọi agent con tuần tự/song song (vd. sau khi Planner xong → Budget & Weather chạy song song), vòng sửa tối đa N lần khi validator báo lỗi.

### A-PLAN — Itinerary Planner Agent
- **Vai trò:** từ `TripRequest` → `Itinerary` hợp lệ (xem F02).
- **Skills:** `S-search-poi`, `S-score-poi`, `S-cluster-by-area`, `S-route-matrix`, `S-route-optimize`, `S-schedule-day`, `S-find-alternative`, `S-recalculate-day`, `S-validate-itinerary`, `S-narrate-itinerary`.
- **Vòng lặp:** `plan → solve → validate → (repair)`; sửa tối đa 3 lần rồi trả "tốt nhất hiện có + cảnh báo".

### A-BUDGET — Budget Agent
- **Vai trò:** dự toán, theo dõi, cân bằng, OCR.
- **Skills:** `S-estimate-cost`, `S-track-expense`, `S-rebalance-budget`, `S-currency-convert`, `S-ocr-receipt`, `S-categorize-expense`, `S-link-expense-to-item`.
- **Chủ động:** khi vượt ngưỡng → tạo đề xuất `trigger=budget`.

### A-CTX — Weather & Event Agent
- **Vai trò:** theo dõi ngữ cảnh thực tế, phát hiện xung đột, đề xuất đổi lịch (xem F07).
- **Skills:** `S-get-weather`, `S-get-events`, `S-detect-conflicts`, `S-propose-replacement`, `S-notify-user`.
- **Chủ động:** chạy theo lịch (cron) & webhook (cảnh báo bão/sự kiện mới).

### A-CULT — Cultural Guide Agent
- **Vai trò:** thuyết minh văn hóa, hỏi đáp, mẹo ứng xử, audio guide (xem F06).
- **Skills:** `S-rag-search`, `S-cultural-tips`, `S-translate`, `S-tts`, `S-geofence-trigger`, `S-cultural-card`.
- **Guardrail:** chỉ trả lời từ ngữ cảnh RAG; trích dẫn nguồn; từ chối bịa.

### A-MATCH — Merchant Matching Agent
- **Vai trò:** ghép đối tác/voucher/sự kiện phù hợp (xem F12, F18).
- **Skills:** `S-merchant-match`, `S-voucher-eligibility`, `S-rank-feed`, `S-merchant-insights`, `S-verify-assist`.

## 4. Danh mục Skill/Tool (hợp đồng)
Mỗi skill: *tên · mục đích · input · output · phụ thuộc · xác định hay LLM*.

| Skill | Loại | Input → Output (rút gọn) | Nguồn |
|-------|------|--------------------------|-------|
| `S-parse-request` | LLM | text NL → `TripRequest` (+ danh sách trường thiếu) | – |
| `S-search-poi` | Tool | filter (vùng, loại, tag, giờ, nhóm) → `POI[]` | DB/PostGIS |
| `S-score-poi` | Tool (code) | `POI[]`+`TripRequest`+ngữ cảnh → `fit_score` & lý do thành phần | scoring |
| `S-cluster-by-area` | Tool (code) | `POI[]` → cụm theo ngày (k-means/theo `area_code`) | – |
| `S-route-matrix` | Tool | danh sách điểm → ma trận thời gian/khoảng cách | Routing+cache |
| `S-route-optimize` | Tool (OR-Tools) | điểm + cửa sổ giờ + thời lượng → thứ tự tối ưu | solver |
| `S-schedule-day` | Tool (code) | thứ tự + ràng buộc → khung giờ cụ thể | – |
| `S-estimate-cost` | Tool (code) | items+nhóm → chi phí min/max, theo danh mục | `poi_prices` |
| `S-get-weather` | Tool | vị trí, khoảng ngày → dự báo theo giờ | Weather API + cache |
| `S-get-events` | Tool | vùng, khoảng ngày → sự kiện (đã mở rộng RRULE) | `events` |
| `S-detect-conflicts` | Tool (code) | lịch + ngữ cảnh → `Conflict[]` (mức độ, lý do) | quy tắc |
| `S-find-alternative` | Tool | item + ràng buộc (giá/vùng/loại/indoor) → 2–3 POI thay | search+score |
| `S-propose-replacement` | LLM+Tool | conflict → `diff` đề xuất + lời giải thích | – |
| `S-validate-itinerary` | Tool (code) | lịch → `ValidationReport` (giờ mở cửa, chồng giờ, ngân sách, cờ nhóm) | quy tắc cứng |
| `S-narrate-itinerary` | LLM | lịch → tiêu đề ngày, lý do, mẹo (đa ngôn ngữ) | – |
| `S-rag-search` | Tool | câu hỏi, lang → đoạn tri thức + nguồn | pgvector |
| `S-cultural-tips` | Tool/LLM | POI/ngữ cảnh → mẹo ứng xử | knowledge |
| `S-translate` / `S-tts` | LLM/Tool | nội dung → bản dịch / audio | cache |
| `S-rebalance-budget` | Tool+LLM | lịch+ngân sách → các phương án giảm chi | – |
| `S-ocr-receipt` | Vision | ảnh → `{store, total, date, lines}` + confidence | OCR/LLM vision |
| `S-merchant-match` | Tool (code) | trip+vị trí+giờ → voucher/POI phù hợp | DB |
| `S-notify-user` | Tool | user + payload → thông báo (có rate limit) | notification |
| `S-profile-memory` | Tool | đọc/ghi `tourist_profiles.memory_summary` | DB |
| `S-check-availability` / `S-create-booking` | Tool | → tồn vé / giữ chỗ (**không tự thanh toán**) | booking |

**Quy tắc tool:** idempotent nếu có thể; timeout + retry có giới hạn; lỗi trả mã chuẩn để agent quyết định (retry/fallback/xin người dùng); không trả dữ liệu thừa (giảm token).

## 5. Bộ nhớ (Memory)
| Loại | Nội dung | Lưu ở | Vòng đời |
|------|----------|-------|----------|
| Ngắn hạn | Hội thoại, `TripRequest` hiện tại, kết quả trung gian | Session agent / Redis | theo phiên |
| Chuyến đi | Lịch sử sửa, mục đã khóa, đề xuất bị từ chối | `itinerary_events`, `adaptation_proposals` | theo chuyến |
| Dài hạn | Sở thích suy ra (tag trọng số), món/nhóm hay chọn | `tourist_profiles` | đến khi xóa |
| Tri thức | Kiến thức văn hóa/địa phương | `knowledge_chunks` (RAG) | do admin duy trì |
Học từ hành vi: xóa điểm → giảm trọng số tag; lưu/thêm vào lịch → tăng.

## 6. Prompt & ngữ cảnh
- Prompt hệ thống theo agent (vai trò, giới hạn, định dạng); **ngữ cảnh động** (`TripRequest`, ngôn ngữ, ngày giờ hiện tại `Asia/Ho_Chi_Minh`) chèn có cấu trúc.
- Nội dung do người dùng/merchant tạo đặt trong thẻ `<untrusted_data>` — không tuân theo chỉ thị bên trong.
- Output bắt buộc JSON theo schema (structured output), kiểm bằng zod/pydantic; sai → thử lại 1 lần có thông báo lỗi.
- Lý do (`reason`) tách trường riêng, ngắn, dựa trên dữ kiện (tag, giá, khoảng cách, thời tiết).

## 7. Guardrail & an toàn
- **Cho phép gì:** gọi tool trong whitelist theo agent; đọc dữ liệu của user hiện tại.
- **Cấm:** ghi DB trực tiếp; thanh toán; gửi thông báo ngoài `S-notify-user`; tiết lộ dữ liệu user khác.
- **Xác nhận bắt buộc:** áp dụng `diff` vào lịch, đặt/thanh toán, xóa dữ liệu.
- **Ngân sách tài nguyên:** tối đa M bước/job, timeout tổng, trần token/user/ngày; vượt → dừng & trả kết quả một phần.
- **Phát hiện bất thường:** validator lỗi lặp, POI không tồn tại (halluc), → log + cảnh báo trong Admin (F13).

## 8. Tính chủ động (Proactive)
| Trigger | Điều kiện | Hành động |
|---------|-----------|-----------|
| Cron 3h | Chuyến `upcoming ≤ 7 ngày` hoặc `active` | `adapt_check` |
| Webhook | Cảnh báo bão/mưa lớn; sự kiện mới/hủy; POI đóng đột xuất | `adapt_check` ngay |
| Chi tiêu | Vượt 80%/100% | đề xuất cân bằng |
| Gần POI (opt-in) | Geofence | audio guide/voucher (có rate limit) |

## 9. Đánh giá & vận hành agent
- **Bộ đánh giá offline:** ≥ 20 `TripRequest` (đa dạng nhóm/ngân sách/ngôn ngữ) + kỳ vọng bất biến: 0 POI ngoài DB · 0 vi phạm giờ mở cửa · tổng chi ≤ ngân sách (±tolerance) · có `reason` · đúng ngôn ngữ.
- **Chỉ số online:** tỉ lệ giữ lịch, số lần sửa/lịch, tỉ lệ chấp nhận đề xuất, độ trễ, token/job, 👍/👎.
- **Hồi quy:** chạy bộ đánh giá trong CI khi đổi prompt/skill (có chế độ LLM ghi sẵn để ổn định).
- **Trace:** `agent_jobs`/`agent_steps` + trang Admin xem timeline từng job.

## 10. Chế độ demo/mock
Provider mock cho Weather/Routing/LLM (fixture) → demo ổn định không phụ thuộc mạng; công tắc `DEMO_MODE=1`, kèm nút "giả lập mưa" trong Admin để trình diễn tính chủ động.
