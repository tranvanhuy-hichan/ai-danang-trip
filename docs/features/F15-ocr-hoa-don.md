# F15 — Nhận diện hóa đơn (OCR Expense Recognition)

**Phase:** P2 · **Actor:** Tourist · **Phụ thuộc:** F05

## Mục tiêu
Chụp hóa đơn → hệ thống tự điền khoản chi, giảm nhập tay.

## Luồng
1. Người dùng chụp/tải ảnh hóa đơn tại một mục lịch trình.
2. Backend gọi OCR + LLM vision trích xuất: **tên cửa hàng, ngày giờ, tổng tiền, tiền tệ, danh sách dòng (tùy chọn)**.
3. Gợi ý **danh mục** (ăn uống/di chuyển/mua sắm…) và **liên kết** với mục lịch trình gần nhất theo giờ/vị trí.
4. Hiển thị bản nháp → người dùng xác nhận/sửa → lưu `expense` (kèm ảnh gốc).

## Quy tắc nghiệp vụ
- Có điểm tin cậy (`confidence`); dưới ngưỡng yêu cầu người dùng kiểm tra.
- Hỗ trợ hóa đơn tiếng Việt/Anh; quy đổi tiền tệ.
- Ảnh lưu mã hóa, người dùng xóa được; không dùng ảnh để huấn luyện mô hình.
- Phát hiện trùng (cùng tổng + thời điểm) → cảnh báo.

## API
`POST /trips/{id}/expenses:scan` (multipart) → trả bản nháp · `POST /expenses` (xác nhận)

## Agent/Skill
**Budget Agent**: `S-ocr-receipt`, `S-categorize-expense`, `S-link-expense-to-item`.

## Nghiệm thu
- [ ] Bộ 30 hóa đơn mẫu: tổng tiền đúng ≥ 90%.
- [ ] Người dùng luôn xác nhận trước khi lưu.
