# F05 — Dự toán & theo dõi ngân sách

**Phase:** P0 (dự toán + hiển thị) → P1 (ghi chi tiêu, cảnh báo, cân bằng tự động) → P2 (OCR – F15)

## Mục tiêu
Du khách biết trước và kiểm soát trong chuyến đi: **tổng chi, từng loại, từng ngày**.

## Chức năng
1. **Dự toán** (P0) — mỗi `Item` có `cost_est` (vé, ăn uống theo `price_level`/menu, di chuyển theo km, lưu trú nếu có). Tổng hợp theo ngày & danh mục: **ăn uống · di chuyển · lưu trú · tham quan · khác**. Hiển thị khoảng (min–max) khi không chắc.
2. **Ghi chi tiêu thực tế** (P1) — nhập tay nhanh theo mục lịch trình (số tiền, danh mục, ghi chú), hoặc quét hóa đơn (F15).
3. **So sánh & cảnh báo** (P1) — so với ngân sách ban đầu; ngưỡng 80% / 100% → thông báo; hiển thị burn-rate ("đang tiêu nhanh hơn 25% dự kiến").
4. **Cân bằng ngân sách bằng AI** (P1) — Budget Agent đề xuất: thay quán đắt bằng quán tương đương, bớt hoạt động trả phí, đổi phương tiện; chỉ áp dụng khi người dùng xác nhận.
5. **Đa tiền tệ** (P1) — hiển thị VND + tiền của khách (USD/KRW/…); tỉ giá cache theo ngày.

## Quy tắc nghiệp vụ
- Nguồn giá ưu tiên: **giá do merchant cung cấp (đã xác thực)** > giá trung bình do admin nhập > ước lượng theo `price_level`. Gắn nhãn độ tin cậy (`price_source`).
- Chi phí chung cho cả nhóm vs theo đầu người: lưu `pricing_model` (per_person | per_group | per_child_discount).
- Trẻ em: áp dụng giá trẻ em/miễn phí theo tuổi khi POI có cấu hình.
- Không cộng dồn trùng (vé combo Bà Nà đã gồm cáp treo).

## Dữ liệu
`budgets`, `budget_categories`, `expenses`, `poi_prices` (xem CSDL).

## API
`GET /trips/{id}/budget` · `POST /trips/{id}/expenses` · `POST /trips/{id}/budget:rebalance` (trả đề xuất, chưa áp dụng) · `POST …:rebalance/apply`

## Agent/Skill
**Budget Agent**: `S-estimate-cost`, `S-track-expense`, `S-rebalance-budget`, `S-currency-convert`.

## Nghiệm thu
- [ ] Tổng dự toán = tổng các mục (kiểm thử đơn vị với trẻ em/giá nhóm).
- [ ] Cảnh báo đúng ngưỡng.
- [ ] Rebalance giảm tổng chi ≥ mức yêu cầu mà không phá ràng buộc giờ.
