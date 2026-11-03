# Định dạng JSON lịch trình

```json
{
  "title": "3 ngày Đà Nẵng cho gia đình",
  "request": { "days": 3, "start_date": "2026-11-07", "adults": 2, "children": 1, "budget_vnd": 6000000, "pace": "relaxed", "transport": "motorbike" },
  "days": [
    {
      "date": "2026-11-07",
      "theme": "Biển và Sơn Trà",
      "items": [
        {
          "start": "08:30", "end": "10:00",
          "kind": "poi",
          "poi_slug": "bai-bien-my-khe",
          "name": "Bãi biển Mỹ Khê",
          "reason": "Biển sạch, hợp trẻ nhỏ (family_score 85), nắng còn dịu buổi sáng",
          "cost_vnd": 0,
          "travel_from_prev": { "mode": "motorbike", "minutes": 12, "estimate": true }
        }
      ],
      "day_cost_vnd": 450000
    }
  ],
  "total_cost_vnd": 4200000,
  "assumptions": ["Chưa biết khách sạn nên lấy trung tâm Hải Châu làm điểm xuất phát"],
  "warnings": ["Giá vé Ngũ Hành Sơn là dữ liệu tham khảo chưa xác minh"],
  "rain_alternatives": [{ "replaces": "bai-bien-my-khe", "poi_slug": "bao-tang-3d-art-in-paradise" }]
}
```

Quy ước:
- `kind`: `poi` | `meal` | `event` | `free`. `poi_slug` bắt buộc với `poi`/`meal`/`event` có địa điểm; `free` (nghỉ) thì để `null`.
- Giờ `HH:MM` 24h, giờ Việt Nam. `cost_vnd` là tổng cho cả nhóm, số nguyên VND; chưa rõ thì `null` (không điền 0).
- `travel_from_prev` bỏ qua với mục đầu ngày. `estimate` luôn `true` (do `estimate_travel`).
- `warnings` và `assumptions` luôn có mặt (mảng, có thể rỗng).
