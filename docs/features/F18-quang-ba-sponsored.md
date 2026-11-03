# F18 — Quảng bá địa điểm có kiểm soát (Sponsored)

**Phase:** P1 · **Actor:** Merchant, Admin · **Phụ thuộc:** F09, F10, F08

## Mục tiêu
Cho chủ cơ sở **đăng ký để địa điểm được ưu tiên hiển thị/gợi ý**, nhưng giữ **niềm tin của du khách**: gợi ý phải luôn phù hợp, minh bạch.

## Gói quảng bá (Giả định)
| Gói | Hiệu ứng |
|-----|----------|
| **Featured in Feed** | Chèn thẻ có nhãn "Được tài trợ" trong feed theo mục tiêu (khu vực, sở thích, thời điểm) |
| **Boost in Planner** | Cộng điểm giới hạn (`sponsor_boost ≤ +10%` `fit_score`) khi POI **đã đạt ngưỡng phù hợp** với yêu cầu |
| **Event Highlight** | Ghim sự kiện/ưu đãi của merchant vào lớp "sự kiện" |

## Nguyên tắc minh bạch & công bằng
1. **Sponsored không bao giờ vượt ràng buộc cứng** (giờ mở, ngân sách, nhóm, accessibility).
2. Có **ngưỡng chất lượng tối thiểu** (`verified` + rating/độ đầy đủ) mới được mua.
3. Luôn gắn **nhãn** "Được tài trợ" ở feed & lịch trình.
4. Giới hạn tần suất (≤ 1 thẻ/6 thẻ; ≤ 1 điểm sponsored/ngày trong lịch AI).
5. Lý do gợi ý vẫn hiển thị trung thực ("hợp sở thích hải sản" chứ không "vì trả tiền").

## Luồng
Merchant chọn gói, mục tiêu, ngân sách, thời gian → Admin duyệt → kích hoạt → theo dõi hiệu quả (F11) → đối soát/thanh toán.

## Dữ liệu
`campaigns`, `campaign_targets`, `campaign_stats`.

## API
`POST /merchant/campaigns` · `GET /merchant/campaigns/{id}/stats` · `POST /admin/campaigns/{id}:approve`

## Nghiệm thu
- [ ] Sponsored không xuất hiện khi POI đóng cửa/không hợp nhóm.
- [ ] Mọi vị trí hiển thị đều có nhãn.
