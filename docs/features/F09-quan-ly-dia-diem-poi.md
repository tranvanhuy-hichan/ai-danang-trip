# F09 — Quản lý địa điểm (Merchant POI Management)

**Phase:** P0 · **Actor:** Merchant, Admin · **Phụ thuộc:** F17, F10

## Mục tiêu
Doanh nghiệp địa phương **tự đăng ký & quản lý** địa điểm để được hiển thị/gợi ý trong lịch trình và feed. Đây cũng là nguồn dữ liệu chính cho AI.

## Chức năng
- **Đăng ký tài khoản đối tác** → tạo hồ sơ doanh nghiệp (xem F10).
- **Tạo/sửa POI**: tên (đa ngôn ngữ), loại (`restaurant|hotel|cafe|attraction|activity|craft_village|spa|...`), địa chỉ + **ghim tọa độ trên bản đồ**, mô tả, liên hệ, website.
- **Giờ mở cửa** theo thứ/ngoại lệ ngày lễ; **thời lượng tham quan gợi ý**; **ngày nghỉ**.
- **Menu / bảng giá / danh sách dịch vụ** (item, giá, đơn vị, ảnh).
- **Hình ảnh & video** (upload S3, tự nén/resize).
- **Tiện ích**: bãi đỗ xe, máy lạnh, ghế trẻ em, nhà vệ sinh, wifi, lối đi xe lăn, chấp nhận thẻ, nói được tiếng Anh/Hàn/Trung, ăn chay/halal…
- **Tags** văn hóa/ẩm thực (chọn từ danh mục chuẩn do admin quản lý) → dùng cho matching.
- **Trạng thái**: `draft → pending_review → approved | rejected → suspended`; mỗi lần sửa nội dung quan trọng có thể quay lại `pending_review` (cấu hình).
- **Cập nhật nhanh**: "tạm đóng hôm nay", "hết chỗ" → ảnh hưởng gợi ý tức thì.

## Quy tắc nghiệp vụ
- POI chỉ vào pool gợi ý khi `approved` **và** merchant `verified` (hoặc POI do admin nhập).
- Trường bắt buộc: tên, loại, tọa độ, giờ mở cửa, ≥ 1 ảnh, mô tả ≥ N ký tự.
- Dịch tự động mô tả sang EN (AI) → merchant xem lại; bản gốc giữ nguyên.
- POI nằm ngoài vùng phục vụ hiện tại bị từ chối/đưa vào hàng chờ vùng khác.
- Chống trùng: cảnh báo POI cùng tên trong bán kính 50 m.
- Merchant chỉ sửa POI của mình (RBAC + ownership).
- Mọi thay đổi ghi `poi_audit_log`.

## Dữ liệu
`merchants`, `pois`, `poi_translations`, `poi_hours`, `poi_prices`/`menu_items`, `poi_media`, `poi_amenities`, `poi_tags` (xem CSDL).

## API
`POST /merchant/pois` · `PUT /merchant/pois/{id}` · `POST /merchant/pois/{id}:submit` · `POST /merchant/pois/{id}/media` · `PATCH /merchant/pois/{id}/status-now` · Công khai: `GET /pois`, `GET /pois/{id}`

## Agent/Skill
`S-translate-poi`, `S-quality-check-poi` (AI kiểm thiếu/sai: thiếu giờ, mô tả sơ sài, ảnh mờ), `S-merchant-match` (xem F12).

## Nghiệm thu
- [ ] Merchant tạo POI đầy đủ trong < 5 phút.
- [ ] POI chưa duyệt không xuất hiện ở gợi ý/feed.
- [ ] Sửa giờ mở cửa → lịch trình liên quan được cảnh báo.
