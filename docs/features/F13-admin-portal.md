# F13 — Cổng quản trị hệ thống (Admin Portal)

**Phase:** P0 (duyệt POI/merchant, dữ liệu sự kiện, danh mục) → P1 (thống kê, giám sát AI) · **Actor:** Admin (+ Editor, Moderator)

## Nhóm chức năng
| Nhóm | Nội dung | Phase |
|------|----------|-------|
| **Người dùng** | Danh sách tài khoản du khách/đối tác, khóa/mở khóa, phân quyền, xem lịch sử hoạt động | P0 |
| **Địa điểm** | Hàng chờ duyệt POI & hình ảnh, phê duyệt/từ chối kèm lý do, quản lý danh mục/tags, xử lý POI vi phạm, **nhập POI trực tiếp (seed data)** | P0 |
| **Xác thực đối tác** | Xem hồ sơ, cấp/thu hồi huy hiệu (F10) | P0 |
| **Dữ liệu & nội dung** | Quản lý **sự kiện/lễ hội** (có lặp), kho tri thức văn hóa (RAG), bài feed biên tập, danh mục tag chuẩn; import CSV/GeoJSON | P0 |
| **Thống kê** | Số người dùng, chuyến đi tạo, lịch sinh, POI được quan tâm nhất, tỉ lệ duyệt | P1 |
| **Giám sát AI** | Log phiên agent (prompt/tool call/kết quả/độ trễ/chi phí token), tỉ lệ lỗi validator, feedback 👍/👎, bộ test hồi quy | P1 |
| **Dịch vụ tích hợp** | Trạng thái API thời tiết/bản đồ/thanh toán, quota, bật/tắt feature flag | P1 |
| **Sponsored/Thanh toán** | Duyệt chiến dịch quảng bá, đối soát doanh thu | P1–P2 |

## Vai trò quản trị (RBAC)
`super_admin` (toàn quyền) · `moderator` (duyệt POI/UGC) · `content_editor` (sự kiện, văn hóa) · `analyst` (chỉ xem thống kê).

## Quy tắc nghiệp vụ
- Mọi hành động quản trị ghi `admin_audit_log` (ai, làm gì, khi nào, trước/sau).
- Duyệt/từ chối bắt buộc có lý do khi từ chối; gửi thông báo cho merchant.
- Xóa là **xóa mềm**; xóa vĩnh viễn chỉ super_admin.
- SLA duyệt mục tiêu: ≤ 48h; hiển thị hàng chờ quá hạn.

## API
Tiền tố `/admin/*`: `users`, `pois`, `verifications`, `events`, `knowledge`, `tags`, `stats`, `agent-logs`, `audit-log`.

## Nghiệm thu
- [ ] Moderator duyệt POI → xuất hiện trong gợi ý/feed.
- [ ] Mọi thao tác có audit log.
- [ ] Analyst không thể sửa dữ liệu.
