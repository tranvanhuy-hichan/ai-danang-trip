# F03 — Chỉnh sửa & quản lý lịch trình

**Phase:** P0 · **Actor:** Tourist, Planner Agent · **Phụ thuộc:** F02

## Mục tiêu
Lịch AI là *bản nháp tốt*; người dùng toàn quyền chỉnh bằng tay **hoặc** bằng lời để AI chỉnh.

## Chỉnh tay
- Thêm/xóa điểm (tìm từ danh bạ POI hoặc từ mục đã lưu ở Feed – F08).
- Kéo thả đổi thứ tự trong ngày / sang ngày khác.
- Đổi giờ bắt đầu, thời lượng; **ghim (lock)** điểm bắt buộc.
- Ghi chú riêng cho từng mục.
- Sau mỗi thay đổi: **tự tính lại** thời gian di chuyển, giờ kế tiếp, chi phí; hiển thị cảnh báo xung đột (quá giờ đóng cửa, chồng giờ, vượt ngân sách, di chuyển quá xa).

## Chỉnh bằng AI (lệnh tự nhiên)
Ví dụ: *"Thay quán hải sản ngày 2 bằng quán rẻ hơn"*, *"Ngày 3 giảm đi bộ"*, *"Thêm một điểm check-in hoàng hôn"*, *"Tìm điểm tương đương Bà Nà nhưng ít đông"*.
- Planner Agent gọi `S-find-alternative` (cùng loại/vùng/giá ±, giữ khung giờ) và đề xuất **2–3 phương án** + chênh lệch (giá, thời gian, lý do).
- Người dùng **Chấp nhận / Từ chối**; không tự áp dụng thay đổi lớn nếu chưa xác nhận.

## Quản lý
- Lưu nhiều lịch trình; nhân bản; đổi tên; xóa mềm.
- **Phiên bản**: mỗi lần lưu tạo version, có Undo/Redo + khôi phục.
- Chia sẻ qua link chỉ-xem (P1); xuất PDF/ICS vào lịch (P1).
- Hoạt động offline cơ bản: cache lịch cuối (Flutter, lưu local bằng Drift/Isar) (P1).

## Quy tắc nghiệp vụ
- Sửa tay không gọi LLM (nhanh, rẻ); chỉ phần tính lại dùng solver/Maps.
- Mục khóa không bị di chuyển bởi tối ưu tự động.
- Mọi thao tác ghi `itinerary_events` (audit + học sở thích: điểm bị xóa → giảm trọng số tag tương ứng).

## API
`PATCH /itineraries/{id}/items/{itemId}` · `POST /itineraries/{id}/items` · `DELETE …` · `POST /itineraries/{id}:reorder`
`POST /itineraries/{id}:ai-edit` (body: `instruction`) · `POST /itineraries/{id}/versions/{v}:restore`

## Agent/Skill
`S-find-alternative`, `S-recalculate-day`, `S-validate-itinerary`, `S-parse-edit-instruction`.

## Nghiệm thu
- [ ] Kéo thả → lịch tính lại < 1 giây (không LLM).
- [ ] AI-edit trả ≥ 2 phương án có lý do; từ chối không thay đổi dữ liệu.
- [ ] Undo/Redo đúng cho 10 thao tác liên tiếp.
