# F10 — Xác thực & uy tín đối tác

**Phase:** P0 (duyệt thủ công) → P1 (huy hiệu, cảnh báo tự động) · **Actor:** Merchant, Admin

## Mục tiêu
Đảm bảo thông tin trong hệ thống **đáng tin**, vì AI sẽ dựa vào đó để đề xuất cho du khách.

## Luồng xác thực
1. Merchant gửi hồ sơ: giấy phép kinh doanh/ĐKKD, CCCD người đại diện (tùy), ảnh mặt tiền, địa chỉ.
2. Trạng thái: `unverified → pending → verified | rejected(reason)`.
3. Admin xem hồ sơ, đối chiếu (có thể gợi ý bởi AI: đối chiếu địa chỉ/tọa độ, OCR giấy phép), **duyệt/từ chối kèm lý do**.
4. Khi `verified`, cấp huy hiệu **"Điểm đến bản địa uy tín"** (Trusted Local) hiển thị ở thẻ POI/feed.

## Huy hiệu & điểm uy tín (P1)
`trust_score` = xác thực + độ đầy đủ hồ sơ + rating trung bình + tỉ lệ phản hồi + ít khiếu nại + độ cập nhật dữ liệu. Ngưỡng cao → huy hiệu **Trusted Local**; ảnh hưởng nhẹ đến `fit_score`.

## Cảnh báo & tạm ngưng
- Du khách có thể **báo sai thông tin** (đóng cửa, sai giá, sai vị trí) → hàng chờ admin.
- Tự động đánh cờ: nhiều báo cáo, rating giảm mạnh, giờ mở cửa mâu thuẫn → `flagged` → admin xem.
- Admin có thể `suspend` POI/merchant (ẩn khỏi gợi ý, lịch trình hiện cảnh báo & đề xuất thay – F07).

## Quy tắc nghiệp vụ
- Hồ sơ nhạy cảm lưu mã hóa, chỉ admin có quyền xem; xóa sau thời hạn lưu trữ quy định.
- Từ chối phải kèm lý do; merchant được nộp lại.
- Mọi quyết định ghi `verification_audit`.

## Dữ liệu
`merchant_verifications`, `verification_documents`, `poi_reports`, `trust_scores`, `moderation_actions`.

## API
`POST /merchant/verification` · `GET /admin/verifications?status=` · `POST /admin/verifications/{id}:approve|reject` · `POST /pois/{id}/reports`

## Agent/Skill
`S-verify-assist` (OCR + đối chiếu), `S-detect-anomaly-poi`.

## Nghiệm thu
- [ ] Luồng nộp → duyệt → huy hiệu hiện trên POI.
- [ ] POI bị suspend không còn xuất hiện trong gợi ý mới; lịch cũ nhận cảnh báo.
