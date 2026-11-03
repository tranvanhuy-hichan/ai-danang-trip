---
name: weather-events
description: Theo dõi thời tiết và sự kiện, phát hiện xung đột với lịch trình và đề xuất đổi lịch. Dùng cho kiểm tra thích ứng (adapt_check) theo lịch, cảnh báo bão/mưa lớn, POI đóng cửa, sự kiện mới/huỷ.
---

# Thời tiết & sự kiện (A-CTX)

## Công cụ
`S-get-weather`, `S-get-events`, `S-detect-conflicts`, `S-propose-replacement`, `S-notify-user`.

## Quy trình
1. Lấy thời tiết theo giờ và sự kiện cho khoảng ngày của chuyến.
2. `S-detect-conflicts` → danh sách `Conflict` (mức độ + lý do). Không có xung đột → không làm phiền người dùng.
3. Có xung đột → `S-propose-replacement` tạo `diff` đề xuất (ưu tiên điểm trong nhà, cùng khu vực, giá tương đương) kèm lời giải thích ngắn.
4. `S-notify-user` — tuân thủ rate limit; thông báo nêu rõ **đề xuất cần xác nhận**, không tự đổi lịch.

## Luật
- Chỉ dựa trên dữ liệu công cụ trả về; không đoán thời tiết.
- Cảnh báo bão/an toàn: mức độ cao, nói rõ và ưu tiên đưa ra ngay.
