# F11 — Dashboard thống kê đối tác

**Phase:** P1 · **Actor:** Merchant · **Phụ thuộc:** F08, F09, F12

## Mục tiêu
Cho đối tác thấy **hiệu quả** khi có mặt trên hệ thống → động lực duy trì và đăng ký quảng bá.

## Chỉ số (phễu)
`Hiển thị gợi ý (impression) → Xem chi tiết (view) → Lưu (save) → Thêm vào lịch trình (add) → Check-in/Đặt vé/Dùng voucher (conversion)`

| Nhóm | Chỉ số |
|------|--------|
| Tiếp cận | Lượt hiển thị trong gợi ý AI, trong feed; theo ngày/tuần/tháng |
| Quan tâm | Lượt xem, lượt lưu, **số lần được thêm vào lịch trình** |
| Chuyển đổi | Vé đã bán, voucher đã dùng, doanh thu qua nền tảng |
| Khán giả | Quốc gia/ngôn ngữ, nhóm (gia đình/cặp đôi/bạn bè), sở thích phổ biến (ẩn danh, gộp) |
| Chất lượng | Rating, đánh giá, điểm uy tín, lý do bị bỏ qua (nếu có) |
| Chiến dịch | Hiệu quả từng ưu đãi/sponsored: chi phí, CTR, chuyển đổi |

## Tính năng
- Biểu đồ xu hướng, so sánh kỳ trước.
- **Gợi ý cải thiện bằng AI**: "Thiếu ảnh món ăn → tăng lưu 30%", "Giờ mở cửa chưa có Chủ nhật".
- Xuất CSV.

## Quy tắc nghiệp vụ
- Dữ liệu khách chỉ tổng hợp/ẩn danh (k-anonymity: nhóm < 5 không hiển thị).
- Số liệu từ bảng tổng hợp `poi_stats_daily` (job nền), không query trực tiếp bảng sự kiện thô.

## Dữ liệu
`feed_events`, `itinerary_events`, `poi_stats_daily`, `vouchers`, `bookings`.

## API
`GET /merchant/pois/{id}/stats?from&to&granularity` · `GET /merchant/insights` · `GET /merchant/stats/export.csv`

## Agent/Skill
`S-merchant-insights`.

## Nghiệm thu
- [ ] Số liệu khớp bảng sự kiện thô trong test đối soát.
- [ ] Merchant A không thấy dữ liệu merchant B.
