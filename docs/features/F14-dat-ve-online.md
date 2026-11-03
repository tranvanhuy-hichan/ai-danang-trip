# F14 — Đặt vé online tại điểm đến

**Phase:** P1 (đặt chỗ/đặt vé + mã QR, thanh toán giả lập/sandbox) → P2 (thanh toán thật, đối soát) · **Actor:** Tourist, Merchant

## Mục tiêu
Từ lịch trình, đặt luôn **vé tham quan/hoạt động/tour/bàn ăn** mà không rời nền tảng; merchant nhận khách có kế hoạch.

## Phạm vi sản phẩm (Giả định — cần chốt)
- **Vé tham quan & hoạt động**: Bà Nà Hills, Công viên Châu Á, show diễn, tour đảo, lớp học nghề…
- **Đặt bàn nhà hàng** (có/không đặt cọc).
- Ngoài phạm vi ban đầu: vé máy bay, khách sạn (có thể deep-link sang đối tác).

## Luồng
1. Trong thẻ POI/lịch trình bấm **"Đặt vé"** (chỉ POI có `bookable=true`).
2. Chọn **ngày/giờ/loại vé/số lượng** (người lớn/trẻ em, giá theo `ticket_types`); hệ thống kiểm tra **tồn kho/slot**.
3. Giữ chỗ (hold 10–15 phút) → thanh toán.
4. Xác nhận → tạo `booking` + **vé QR** (kèm vào lịch trình, gửi email/lưu ví) → **tự cập nhật giờ trong lịch trình & chi phí thực** (F05).
5. Tại điểm: merchant quét QR → `checked_in`.
6. **Hủy/đổi** theo chính sách hoàn của merchant; nếu lịch đổi do thời tiết (F07) → gợi ý đổi/hoàn vé.

## Tích hợp thanh toán (Giả định)
Cổng nội địa (VNPay/MoMo/PayOS) + thẻ quốc tế (Stripe) cho khách nước ngoài. Giai đoạn đầu: **sandbox/giả lập**. Webhook xác nhận thanh toán, idempotency key, đối soát hằng ngày.

## Quy tắc nghiệp vụ
- Giữ chỗ trừ tồn kho nguyên tử (transaction/lock); hết hạn hold → trả tồn.
- Giá chốt tại thời điểm đặt (`price_snapshot`).
- Phí hoa hồng nền tảng cấu hình theo merchant (`commission_rate`).
- Không lưu số thẻ; chỉ token của cổng thanh toán.
- Mã QR ký số (JWT/HMAC) chống giả; một lần dùng.

## Dữ liệu
`ticket_types`, `inventory_slots`, `bookings`, `booking_items`, `payments`, `refunds`.

## API
`GET /pois/{id}/availability?date` · `POST /bookings` (hold) · `POST /bookings/{id}:pay` · `POST /payments/webhook` · `POST /bookings/{id}:cancel` · `POST /merchant/bookings:check-in`

## Agent/Skill
`S-check-availability`, `S-create-booking` (agent chỉ **chuẩn bị**, người dùng luôn bấm xác nhận thanh toán — không để agent tự chi tiền).

## Nghiệm thu
- [ ] Hai người đặt slot cuối cùng cùng lúc: chỉ một thành công.
- [ ] Đặt xong → vé hiện trong lịch trình; QR quét hợp lệ đúng một lần.
