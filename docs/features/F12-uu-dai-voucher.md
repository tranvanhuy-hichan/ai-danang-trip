# F12 — Ưu đãi & voucher thông minh (Intelligent Merchant Matching)

**Phase:** P2 · **Actor:** Merchant, Tourist, Merchant Matching Agent

## Mục tiêu
Kết nối đúng ưu đãi của đối tác với đúng du khách, đúng lúc, đúng vị trí — tăng chuyển đổi cho merchant, tiết kiệm cho khách.

## Phía đối tác
- Tạo voucher: loại (% / số tiền / tặng kèm / combo), điều kiện (đơn tối thiểu, số người), **thời gian hiệu lực**, **khung giờ** (happy hour), số lượng tối đa, đối tượng (nhóm gia đình, du khách quốc tế…).
- Theo dõi: phát hành, đã nhận, đã dùng, doanh thu.

## Phía du khách
- Voucher hiển thị trong thẻ POI, lịch trình, bản đồ (lớp "ưu đãi"), thông báo khi **ở gần** (geofence opt-in, giới hạn tần suất).
- **Nhận (claim)** → mã QR có hạn dùng; merchant quét/nhập mã để **redeem**.

## Merchant Matching Agent
Khi sinh/đổi lịch hoặc khi người dùng đến gần: ghép voucher/đối tác phù hợp theo **sở thích + ngân sách + vị trí + thời điểm + còn hiệu lực**, đưa ra gợi ý có nhãn rõ ràng ("Ưu đãi từ đối tác"). Không phá ràng buộc lịch; không spam (tối đa N thông báo/ngày).

## Quy tắc nghiệp vụ
- Mỗi voucher/khách: giới hạn số lần claim; mã dùng một lần, chống sao chép (token ký + trạng thái trong DB).
- Hết hạn tự vô hiệu; hết số lượng không cho claim.
- Voucher không làm thay đổi `fit_score` quá trần boost (xem F18).

## Dữ liệu
`vouchers`, `voucher_claims`, `voucher_redemptions`.

## API
`POST /merchant/vouchers` · `GET /pois/{id}/vouchers` · `POST /vouchers/{id}:claim` · `POST /merchant/vouchers:redeem` (mã QR)

## Agent/Skill
**Merchant Matching Agent**: `S-merchant-match`, `S-voucher-eligibility`, `S-notify-user`.

## Nghiệm thu
- [ ] Claim → QR → redeem một lần; lần hai bị từ chối.
- [ ] Voucher hết hạn/hết số lượng không hiện.
