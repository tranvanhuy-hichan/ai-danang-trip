# 05. Kế hoạch triển khai — phạm vi 30% được phép làm trước

> Ban tổ chức cho phép **implement trước ~30% dự án**. Tài liệu này xác định *30% nào* để tối đa điểm thuyết phục: một **lát cắt dọc (vertical slice)** chạy được từ đầu đến cuối, thể hiện rõ điểm khác biệt (AI Agent + thích ứng ngữ cảnh + hệ sinh thái đối tác), chứ không phải làm rộng nhiều màn hình dở dang.
>
> ⚠ **Cần xác nhận với BTC:** "30%" đo bằng gì (số chức năng? dòng code? demo?), được dùng thư viện/LLM/API nào, có yêu cầu repo/commit riêng không. Kế hoạch dưới đây thiết kế theo nghĩa *"30% chức năng/giá trị cốt lõi chạy được"*.

## 1. Cách chia 30%
Giá trị cốt lõi nằm ở chuỗi: **Yêu cầu → Agent sinh lịch (có lý do) → Sửa → Bản đồ & chi phí → Thích ứng thời tiết/sự kiện → Dữ liệu từ đối tác**.

| Thành phần | Trong 30% (P0)? | Mức độ |
|-----------|------------------|--------|
| F17 Auth + i18n **10 ngôn ngữ** + guest | ✅ | Đăng nhập email/Google, 3 vai trò; UI đủ 10 ngôn ngữ (ARB, dịch máy + rà soát vi/en), nội dung dịch bằng LLM có cache |
| F01 Thu thập nhu cầu | ✅ | Wizard + nhập NL → TripRequest |
| F02 Sinh lịch AI | ✅ **trọng tâm** | Pipeline đầy đủ: lọc → chấm điểm → cụm → tối ưu tuyến → validator → narration |
| F03 Chỉnh sửa | ✅ | Thêm/xóa/kéo thả/ghim + AI-edit "thay điểm" |
| F04 Bản đồ | ✅ | Marker, polyline, khoảng cách/thời gian; deep link dẫn đường |
| F05 Ngân sách | ✅ cơ bản | Dự toán theo danh mục + cảnh báo vượt |
| F07 Thích ứng | ✅ **điểm nhấn** | Weather + sự kiện (cầu Rồng T7/CN); job kiểm tra + đề xuất diff + Accept/Reject; nút "giả lập mưa" |
| F06 Chatbot văn hóa | ✅ cơ bản | RAG ~30 tài liệu, trích nguồn, VI/EN |
| F08 Feed | ✅ cơ bản | Cuộn feed POI/bài văn hóa, Lưu, Thêm vào lịch |
| F09 Merchant POI | ✅ | Đăng ký, tạo/sửa POI + giờ + giá + ảnh, submit duyệt |
| F10 Xác thực | ✅ tối thiểu | Admin duyệt/từ chối; huy hiệu "uy tín" |
| F13 Admin | ✅ tối thiểu | Duyệt POI/đối tác, nhập sự kiện, xem agent log |
| F16 Family/Accessibility | ✅ cờ lọc | Cờ trẻ nhỏ/xe đẩy → ràng buộc cứng |
| F11 Dashboard | ⛔ → mock tĩnh nhỏ (lượt thêm vào lịch) | P1 |
| F12 Voucher · F14 Đặt vé · F15 OCR · F18 Sponsored | ⛔ P1–P2 | Chỉ có thiết kế + thể hiện trong slide/kiến trúc, mockup UI nếu còn thời gian |

## 2. Kịch bản demo (nên thiết kế trước, làm ngược từ đây)
1. **Merchant** đăng ký quán hải sản → tạo POI (giờ, giá, ảnh, tiện ích ghế trẻ em) → submit.
2. **Admin** duyệt → POI có huy hiệu "uy tín".
3. **Du khách (EN)**: "2 adults + 1 toddler, 3 days, 15M VND, love seafood & beaches, avoid long walks" → xác nhận TripRequest.
4. **Agent** sinh lịch (SSE hiển thị tiến độ); mỗi điểm có lý do; quán vừa duyệt xuất hiện nếu phù hợp; tối T7 có **cầu Rồng phun lửa**.
5. Xem **bản đồ** + tổng chi phí; kéo thả đổi thứ tự → tự tính lại; "thay quán ngày 2 bằng quán rẻ hơn" (AI-edit, 3 phương án).
6. **Giả lập mưa** (Admin/nút demo) → Agent chủ động đề xuất đổi Bà Nà/bãi biển sang điểm trong nhà → Accept.
7. **Feed**: lưu 1 điểm → thêm vào lịch → lịch tự cập nhật.
8. **Chatbot**: "Why does the Dragon Bridge breathe fire? What should I wear to Linh Ung pagoda?" → trả lời kèm nguồn.
9. (Slide) Roadmap: voucher, vé online, OCR, quảng bá.

## 3. Backlog theo sprint (gợi ý 3 người)
Vai trò gợi ý: **Huy** – Agent/AI & backend lịch trình · **Tài** – Backend/DB/Merchant/Admin · **Tú** – Flutter app/UX/bản đồ/feed. Merchant & Admin Portal dùng Flutter Web trong cùng `app/`. *(Điều chỉnh theo thế mạnh thực tế.)*

> **Tiến độ:** ✅ CSDL (schema + migration + seed 20 POI) — xem [`backend/README.md`](../backend/README.md). ✅ Khung Flutter (đăng nhập giả lập, 10 ngôn ngữ, wizard, lịch trình mẫu, feed, chat) — xem [`app/README.md`](../app/README.md). Việc kế tiếp: FastAPI skeleton + auth + API POI, spike OpenClaw, mở rộng seed lên ~100 POI.

### Sprint 0 — Nền tảng (≈ 3–4 ngày)
- [ ] Monorepo, CI, Docker Compose (Postgres+PostGIS+pgvector, Redis), migrations.
- [ ] Skeleton **FastAPI (backend/)** + **Flutter (app/)**; auth + RBAC; i18n VI/EN (ARB); sinh client Dart từ OpenAPI.
- [ ] **Spike OpenClaw**: dựng 1 agent + 1 skill gọi tool HTTP; xác nhận cách khai báo skill, memory, streaming.
- [ ] Provider interface + mock (LLM/Weather/Routing).
- [ ] **Seed dữ liệu** ~100 POI, tags, ~15 sự kiện, ~30 tài liệu văn hóa (việc tốn thời gian nhất — bắt đầu sớm, chia nhau).

### Sprint 1 — Lõi AI (≈ 5–6 ngày)
- [ ] `S-search-poi`, `S-score-poi`, `S-route-matrix` (+cache), `S-route-optimize`, `S-schedule-day`, `S-estimate-cost`, `S-validate-itinerary`.
- [ ] Orchestrator + Planner Agent, `S-parse-request`, `S-narrate-itinerary`.
- [ ] Job async + SSE. Bộ **eval 10–20 kịch bản**.
- [ ] Flutter: wizard, màn lịch trình, bản đồ (flutter_map), nhận SSE tiến độ.

### Sprint 2 — Tương tác & thích ứng (≈ 5–6 ngày)
- [ ] Chỉnh sửa tay + lock + tính lại; AI-edit (`S-find-alternative`).
- [ ] Weather & Event Agent, `adaptation_proposals`, scheduler, UI Accept/Reject, nút giả lập mưa.
- [ ] Ngân sách cơ bản + cảnh báo.
- [ ] Chatbot RAG (`S-rag-search`).

### Sprint 3 — Hệ sinh thái & hoàn thiện (≈ 4–5 ngày)
- [ ] Merchant Portal (POI CRUD, submit) + Admin (duyệt, sự kiện, agent log).
- [ ] Feed cơ bản + Lưu → thêm vào lịch.
- [ ] Cờ family/accessibility vào scoring/validator.
- [ ] E2E demo script, polish UI, quay video demo dự phòng, slide.

## 4. Definition of Done (30%)
- [ ] Chạy được toàn bộ **kịch bản demo** ở mục 2 trên môi trường deploy (không chỉ local).
- [ ] Bộ eval agent: **0 POI bịa, 0 vi phạm giờ mở cửa**, ≥ 90% kịch bản trong ngân sách.
- [ ] Mọi thay đổi lịch của agent đều qua xác nhận người dùng.
- [ ] RBAC có test: merchant không sửa POI của người khác.
- [ ] README chạy 1 lệnh (`docker compose up` + seed); `.env.example`; tài liệu API (OpenAPI).
- [ ] Có chế độ `DEMO_MODE` để demo ổn định khi mất mạng/API lỗi.
- [ ] Log agent xem được ở Admin.

## 5. Tiêu chí đánh giá thường gặp (tự rà)
| Tiêu chí | Cách ghi điểm |
|----------|---------------|
| Tính sáng tạo/khác biệt | Agent chủ động thích ứng thời tiết/sự kiện; hệ sinh thái 3 bên; văn hóa địa phương |
| Kỹ thuật | Multi-agent + tool calling + RAG + solver tối ưu tuyến + guardrail (grounded) |
| Hoàn thiện | Vertical slice chạy mượt, dữ liệu thật Đà Nẵng, UI mobile-first |
| Tác động thực tế | Giải quyết rào cản văn hóa/ngôn ngữ; lợi ích cho doanh nghiệp nhỏ |
| Khả thi/mở rộng | Roadmap P1–P2, mô hình doanh thu (hoa hồng vé, sponsored), nhân rộng `[Địa phương]Trip AI` |

## 6. Mô hình kinh doanh (cho phần thuyết trình)
Hoa hồng đặt vé/tour (F14) · Gói quảng bá có nhãn (F18) · Gói Premium cho merchant (dashboard nâng cao) · Dữ liệu tổng hợp ẩn danh cho đơn vị quản lý du lịch (xu hướng khách).

## 7. Rủi ro & phương án dự phòng
| Rủi ro | Dự phòng |
|--------|----------|
| OpenClaw khó/không như kỳ vọng | Spike Sprint 0; giữ lõi là skill/tool độc lập runtime, agent mỏng bọc ngoài → đổi runtime không viết lại logic |
| Thiếu dữ liệu POI chất lượng | Chia nhau seed sớm; dùng nguồn mở (OSM) + bổ sung tay; ưu tiên chất lượng ~100 điểm hơn số lượng |
| Chi phí/độ trễ LLM | Model nhỏ cho parse; cache; DEMO_MODE với kết quả ghi sẵn |
| API ngoài lỗi lúc demo | Mock/cached provider, video dự phòng |
| Làm lan man | Khóa phạm vi theo bảng mục 1; mọi thứ ngoài bảng → backlog P1 |

## 8. Câu hỏi mở cần chốt
1. "30%" được BTC định nghĩa/đo thế nào; có giới hạn công nghệ/nguồn dữ liệu?
2. API OpenClaw cụ thể (khai báo skill, memory, hosting) — chạy cục bộ hay dịch vụ?
3. LLM nào được phép/có ngân sách (Claude/Gemini/open-source)?
4. Phạm vi địa lý demo: chỉ Đà Nẵng hay gồm Hội An/Huế?
5. Đặt vé: thanh toán giả lập là đủ cho cuộc thi?
6. Nguồn dữ liệu sự kiện chính thức (sở Du lịch/UBND) có thể dùng không?
