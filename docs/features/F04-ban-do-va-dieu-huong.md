# F04 — Bản đồ & điều hướng

**Phase:** P0 · **Actor:** Tourist · **Phụ thuộc:** F02, F03

## Mục tiêu
Trực quan hóa lịch trình trên bản đồ, cung cấp khoảng cách/thời gian thật và dẫn đường.

## Chức năng
- **Hiển thị lịch trình** theo ngày: marker đánh số theo thứ tự, màu theo loại (ăn, tham quan, nghỉ…), polyline nối các điểm.
- **Số liệu chặng**: khoảng cách, thời gian dự kiến theo phương tiện (taxi, xe máy, đi bộ), có tính giờ cao điểm (P1).
- **Chạm marker** → thẻ POI (ảnh, giờ mở, giá, rating, nút "đổi điểm", "dẫn đường").
- **Dẫn đường**: mở Google Maps/Apple Maps/Grab bằng deep link; (P2) điều hướng trong app.
- **Vị trí hiện tại** (opt-in): "gần đây có gì?" → gợi ý POI quanh (bán kính), lọc theo giờ mở cửa.
- **Lớp bản đồ** bật/tắt: sự kiện hôm nay, quán đối tác có ưu đãi (F12), nhà vệ sinh/bãi đỗ xe (từ tiện ích POI).
- **Bản đồ ngoại tuyến** (P2): cache tile vùng Đà Nẵng.

## Quy tắc nghiệp vụ
- Cache kết quả định tuyến theo cặp `(from_poi, to_poi, mode, time_bucket)` trong bảng `route_cache` để giảm chi phí API.
- Nếu Maps API lỗi → ước lượng bằng khoảng cách đường chim bay × hệ số (đánh dấu "ước lượng").
- Vị trí người dùng chỉ dùng phía client/được gửi khi họ chủ động bấm; không lưu lịch sử vị trí mặc định.

## Công nghệ (Giả định)
MapLibre GL + tile OSM/MapTiler/Goong (tiết kiệm chi phí, tốt cho VN) · Định tuyến: OSRM/Goong Directions/Google Directions (chọn 1, bọc sau interface `RoutingProvider`).

## API
`GET /itineraries/{id}/map?day=` (GeoJSON) · `GET /routes?from&to&mode` · `GET /pois/nearby?lat&lng&radius&open_now=true`

## Agent/Skill
`S-route-matrix` (dùng chung với Planner), `S-nearby-poi`.

## Nghiệm thu
- [ ] Hiện đúng thứ tự & polyline cho lịch 3 ngày.
- [ ] Số km/phút khớp Maps API ±15%.
- [ ] Hoạt động tốt trên mobile (touch, 60 fps cơ bản).
