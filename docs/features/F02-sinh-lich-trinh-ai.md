# F02 — Sinh lịch trình bằng AI (chức năng cốt lõi)

**Phase:** P0 · **Actor:** Tourist, Itinerary Planner Agent · **Phụ thuộc:** F01, F09 (dữ liệu POI), F07, F04

## Mục tiêu
Từ `TripRequest` tạo lịch trình nhiều ngày, hợp lý về **thời gian, khoảng cách, chi phí, khung giờ mở cửa, thời tiết, sự kiện**.

## Nguyên tắc thiết kế (quan trọng)
> **LLM không bịa địa điểm.** Quy trình là *retrieve → score → solve → narrate*:
> LLM chỉ hiểu yêu cầu và diễn giải; việc **chọn & xếp** do công cụ xác định (scoring + solver) chạy trên dữ liệu POI thật.

## Pipeline
1. **Lọc ứng viên** (SQL/PostGIS): POI `approved`, còn hoạt động, phù hợp nhóm (trẻ nhỏ, accessibility), không thuộc `must_avoid`, thuộc phạm vi vùng.
2. **Chấm điểm phù hợp** `fit_score` 0–100: khớp sở thích (tag), mức giá vs ngân sách, rating, độ phổ biến, độ phù hợp gia đình, mới/lạ so với đã chọn (đa dạng), điểm sự kiện (F07), uy tín đối tác, *sponsored boost có trần* (F18, ghi rõ nhãn).
3. **Chọn tập điểm** theo ngân sách thời gian: mỗi ngày ~ 3–5 hoạt động tùy `pace`; đảm bảo có bữa trưa/tối.
4. **Phân cụm theo địa lý** → mỗi ngày một vùng (Sơn Trà / Hải Châu / Ngũ Hành Sơn – Hội An / Bà Nà…) để giảm di chuyển.
5. **Xếp khung giờ** (sáng 6–11, trưa 11–14, chiều 14–18, tối 18–22) — ràng buộc: giờ mở cửa, thời lượng tham quan (`avg_duration_min`), thời gian di chuyển (Maps API/OSRM, có cache), giờ cao điểm, sự kiện giờ cố định (vd. phun lửa 21:00 tối T7/CN), thời tiết (ngoài trời nắng gắt 11–15 → xếp trong nhà).
6. **Tối ưu tuyến** trong ngày: bài toán TSP có cửa sổ thời gian (OR-Tools); mục tiêu: min tổng di chuyển với penalty vi phạm sở thích.
7. **Dự toán chi phí** từng mục (F05); nếu vượt ngân sách → vòng lặp thay thế điểm đắt bằng điểm tương đương rẻ hơn (tối đa N vòng).
8. **Validator** kiểm tra cứng (giờ mở cửa, chồng giờ, tổng tiền, số điểm/ngày); lỗi → agent sửa.
9. **Narration**: LLM sinh tiêu đề ngày, lý do chọn từng điểm ("vì bạn thích hải sản và có bé nhỏ"), mẹo văn hóa; ngôn ngữ theo `language`.

## Đầu ra `Itinerary`
```
Itinerary { id, trip_id, version, status, total_cost_est, generated_by, days[] }
Day { date, theme, weather_snapshot, items[] }
Item { poi_id, start_time, end_time, type(visit|meal|transit|free), cost_est, travel_from_prev{mode,distance_m,duration_min}, reason, is_locked, notes }
```

## Quy tắc nghiệp vụ
- Mỗi lần sinh tạo **phiên bản** mới (`version`); giữ lịch sử để so sánh/hoàn tác.
- Mục `is_locked` (người dùng ghim) **không bị AI thay** khi sinh lại/thích ứng.
- Mỗi điểm phải có `reason` (giải thích được) — tăng niềm tin & phục vụ chấm điểm cuộc thi.
- Giới hạn regenerate/ngày để kiểm soát chi phí LLM.
- Nếu dữ liệu POI vùng quá ít → báo "độ phủ thấp", không bịa.
- Sponsored chỉ nâng thứ hạng ứng viên, **không phá ràng buộc** (giờ, ngân sách, phù hợp).

## API
`POST /trips/{id}/itineraries:generate` (async, trả `job_id`; stream tiến độ qua SSE: "đang chọn điểm… tối ưu tuyến…")
`GET /itineraries/{id}` · `GET /trips/{id}/itineraries` (versions)

## Agent/Skill
Orchestrator → **Itinerary Planner Agent**: `S-search-poi`, `S-score-poi`, `S-route-optimize`, `S-schedule-day`, `S-estimate-cost`, `S-validate-itinerary`, `S-narrate-itinerary`.

## Nghiệm thu
- [ ] Sinh lịch 3 ngày < 30 giây (p95).
- [ ] 0 điểm ngoài DB; 0 vi phạm giờ mở cửa trên bộ test 20 kịch bản.
- [ ] Tổng chi phí ≤ ngân sách (hoặc cảnh báo rõ).
- [ ] Mỗi mục có lý do; ngôn ngữ đúng với người dùng.
