# F16 — Thân thiện gia đình & Accessibility scoring

**Phase:** P0 (cờ lọc/ràng buộc cứng) → P1 (điểm số, gợi ý chi tiết) · **Actor:** Tourist, Merchant

## Mục tiêu
Du lịch toàn diện: trẻ nhỏ, xe đẩy, người lớn tuổi, người hạn chế vận động được phục vụ tốt — không phải kiểm tra từng địa điểm.

## Dữ liệu thân thiện (do merchant khai báo + admin xác minh + AI suy luận)
- Tiện ích: ghế trẻ em, phòng/chỗ thay tã, menu trẻ em, khu vui chơi, bãi đỗ xe, nhà vệ sinh sạch, máy lạnh.
- Tiếp cận: lối đi xe lăn/xe đẩy, thang máy, bậc thang, địa hình dốc, mặt đường, ghế nghỉ, khoảng cách đi bộ trong khuôn viên.
- Mức vận động: `walking_intensity` (1–5), thời lượng đứng/đi liên tục.

## Chấm điểm
- `family_score` (0–100) và `accessibility_score` (0–100) tính từ trọng số các tiện ích/điều kiện; kèm giải thích ("Có thang máy, có ghế trẻ em, ít bậc").
- **Ràng buộc cứng** khi `TripRequest` có trẻ < 6 / xe đẩy / hạn chế vận động: loại POI `accessibility_score` dưới ngưỡng hoặc `walking_intensity` cao; ưu tiên khung giờ mát, giảm số điểm/ngày, thêm thời gian nghỉ.
- Nhãn trên thẻ POI: "Phù hợp xe đẩy", "Có phòng thay tã"…

## Quy tắc nghiệp vụ
- Điểm do hệ thống tính; merchant không tự đặt điểm, chỉ khai báo dữ kiện.
- Dữ liệu chưa xác minh → hiển thị "Chưa xác minh", hạ trọng số; ưu tiên POI đã xác minh.
- Cho phép du khách phản hồi "thông tin tiện ích sai".

## Dữ liệu
`poi_amenities`, `poi_accessibility` (hoặc JSONB `attributes`), `scores` cache trên `pois`.

## API
Mở rộng bộ lọc `GET /pois?family_friendly=true&stroller=true&wheelchair=true`.

## Agent/Skill
`S-accessibility-score`, dùng trong `S-score-poi` và `S-validate-itinerary` (kiểm tra cờ nhóm).

## Nghiệm thu
- [ ] Yêu cầu có bé 2 tuổi + xe đẩy → 0 điểm không phù hợp; có thời gian nghỉ trưa.
- [ ] Giải thích điểm hiển thị được.
