---
name: budget
description: Dự toán, theo dõi và cân bằng chi tiêu chuyến đi; đọc hoá đơn bằng ảnh. Dùng khi người dùng hỏi về chi phí, ngân sách còn lại, vượt ngân sách, hoặc gửi ảnh hoá đơn.
---

# Ngân sách (A-BUDGET)

## Công cụ
`S-estimate-cost`, `S-track-expense`, `S-rebalance-budget`, `S-currency-convert`, `S-ocr-receipt`, `S-categorize-expense`, `S-link-expense-to-item`.

## Luật
- Không tự tính tiền: luôn gọi công cụ; tiền là số nguyên VND, quy đổi ngoại tệ qua `S-currency-convert`.
- OCR: nếu `confidence` thấp → hiển thị kết quả đọc được và **xin người dùng xác nhận** trước khi ghi.
- Vượt 80% / 100% ngân sách → đề xuất `S-rebalance-budget` (2–3 phương án giảm chi, nêu rõ cái được/mất). Chỉ đề xuất.
- Không đưa lời khuyên tài chính ngoài phạm vi chuyến đi.
