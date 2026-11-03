# Danh sách chức năng

Mỗi chức năng một file, cùng cấu trúc: *Mục tiêu · Actor · User story · Luồng · Quy tắc nghiệp vụ · Dữ liệu · API · Agent/Skill · Nghiệm thu · Phase*.

| Mã | Chức năng | Phân hệ | Phase |
|----|-----------|---------|-------|
| [F01](F01-ho-so-va-thu-thap-nhu-cau.md) | Hồ sơ & thu thập nhu cầu chuyến đi | Du khách | **P0** |
| [F02](F02-sinh-lich-trinh-ai.md) | Sinh lịch trình bằng AI (cốt lõi) | Du khách | **P0** |
| [F03](F03-chinh-sua-lich-trinh.md) | Chỉnh sửa & quản lý lịch trình | Du khách | **P0** |
| [F04](F04-ban-do-va-dieu-huong.md) | Bản đồ & điều hướng | Du khách | **P0** |
| [F05](F05-quan-ly-ngan-sach.md) | Dự toán & theo dõi ngân sách | Du khách | **P0** (cơ bản) / P1 |
| [F06](F06-tro-ly-ai-va-huong-dan-vien-ao.md) | Trợ lý AI & hướng dẫn viên ảo (văn hóa) | Du khách | P0 (chat) / P1 |
| [F07](F07-thich-ung-thoi-tiet-su-kien.md) | Thích ứng thời tiết & sự kiện địa phương | Du khách/Agent | **P0** (thời tiết + sự kiện cơ bản) |
| [F08](F08-bang-tin-kham-pha.md) | Bảng tin khám phá (Feed) & lưu vào hành trình | Du khách | **P0** (cơ bản) |
| [F09](F09-quan-ly-dia-diem-poi.md) | Quản lý địa điểm (Merchant POI) | Đối tác | **P0** |
| [F10](F10-xac-thuc-uy-tin-doi-tac.md) | Xác thực & uy tín đối tác | Đối tác/Admin | P0 (duyệt) / P1 |
| [F11](F11-dashboard-doi-tac.md) | Dashboard thống kê đối tác | Đối tác | P1 |
| [F12](F12-uu-dai-voucher.md) | Ưu đãi & voucher thông minh | Đối tác/Du khách | P2 |
| [F13](F13-admin-portal.md) | Cổng quản trị hệ thống | Admin | **P0** (duyệt POI, sự kiện) |
| [F14](F14-dat-ve-online.md) | Đặt vé online tại điểm đến | Du khách/Đối tác | P1–P2 |
| [F15](F15-ocr-hoa-don.md) | OCR hóa đơn & ghi chi tiêu | Du khách | P2 |
| [F16](F16-gia-dinh-va-accessibility.md) | Thân thiện gia đình & Accessibility scoring | Du khách | **P0** (cờ lọc) / P1 |
| [F17](F17-xac-thuc-phan-quyen-da-ngon-ngu.md) | Xác thực, phân quyền, đa ngôn ngữ | Nền tảng | **P0** |
| [F18](F18-quang-ba-sponsored.md) | Quảng bá địa điểm có kiểm soát (Sponsored) | Đối tác | P1 |

> P0 = nằm trong 30% làm trước. Chi tiết cắt phạm vi: [../05-ke-hoach-trien-khai-30-phan-tram.md](../05-ke-hoach-trien-khai-30-phan-tram.md).
