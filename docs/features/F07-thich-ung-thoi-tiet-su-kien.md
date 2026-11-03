# F07 — Thích ứng thời tiết & sự kiện địa phương (Context-aware, chủ động)

**Phase:** P0 (đọc thời tiết + lịch sự kiện do admin nhập → đề xuất đổi) → P1 (chủ động nền + thông báo) → P2 (sự kiện thời gian thực)

## Mục tiêu
Lịch trình **sống**: tự nhận biết điều kiện thực tế và **chủ động đề xuất** điều chỉnh; người dùng xác nhận.

## Nguồn ngữ cảnh
| Nguồn | Ví dụ | Cách lấy |
|-------|-------|----------|
| Thời tiết | mưa, nắng gắt (UV cao), gió mạnh/bão, biển động, nhiệt độ | API (OpenWeather/WeatherAPI) cache 30–60 phút theo ô lưới |
| Sự kiện định kỳ | **Cầu Rồng phun lửa/nước 21:00 T7–CN**, chợ đêm Sơn Trà, lễ hội cầu ngư, bắn pháo hoa DIFF… | Bảng `events` + quy tắc lặp (RRULE) do admin/merchant nhập |
| Sự kiện một lần | Lễ hội, đường bị cấm, cầu/đường sửa chữa | Admin nhập; (P2) crawl nguồn chính thống |
| Trạng thái POI | đóng cửa đột xuất, kín chỗ | Merchant cập nhật |

## Hai chế độ
1. **Lúc lập lịch** (đồng bộ): Planner đọc dự báo + sự kiện trong khoảng ngày chuyến đi → xếp hoạt động ngoài trời vào ngày/giờ đẹp, xếp "xem phun lửa" vào đúng tối T7/CN, gắn nhãn sự kiện.
2. **Theo dõi nền** (chủ động, P1): job định kỳ (vd. mỗi 3 giờ + trước ngày đi 24h) cho mọi chuyến `active/upcoming`:
   - so sánh dự báo mới với `weather_snapshot` của lịch;
   - phát hiện **xung đột** (mưa lớn vs bãi biển; bão vs Bà Nà; sự kiện bị hủy);
   - Weather & Event Agent sinh **đề xuất thay đổi** (diff) → thông báo (push/email/in-app) → người dùng *Chấp nhận / Bỏ qua*.

## Quy tắc nghiệp vụ
- **Không tự áp dụng thay đổi** khi chưa xác nhận (trừ cảnh báo an toàn khẩn: chỉ cảnh báo).
- Mục `is_locked` chỉ bị cảnh báo, không bị thay.
- Ngưỡng xung đột cấu hình được (vd. xác suất mưa ≥ 60% & POI `outdoor=true`).
- Mỗi đề xuất ghi `reason` và `source` (vd. "Dự báo mưa 80% lúc 14:00 – OpenWeather").
- Chống spam: tối đa 1 đề xuất/ngày/chuyến trừ khi mức độ nghiêm trọng "cao".
- Gợi ý "đẹp theo thời điểm": hoàng hôn Sơn Trà, bình minh Mỹ Khê, lúc ít đông.

## Dữ liệu
`events`, `weather_cache`, `adaptation_proposals`, `notifications`.

## API
`GET /trips/{id}/context` (thời tiết + sự kiện theo ngày) · `GET /trips/{id}/proposals` · `POST /proposals/{id}:accept|reject` · `GET /events?from&to`
Nội bộ: scheduler/worker `adaptation.check_trip(trip_id)`.

## Agent/Skill
**Weather & Event Agent**: `S-get-weather`, `S-get-events`, `S-detect-conflicts`, `S-propose-replacement` (gọi lại Planner `S-find-alternative`), `S-notify-user`.

## Nghiệm thu
- [ ] Kịch bản demo: sửa dữ liệu thời tiết giả → trong ≤ 1 phút sinh đề xuất đổi điểm ngoài trời sang trong nhà.
- [ ] Lịch tối T7 tự chứa "Cầu Rồng phun lửa".
- [ ] Từ chối đề xuất không làm đổi lịch.
