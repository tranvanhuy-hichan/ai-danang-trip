# F01 — Hồ sơ & thu thập nhu cầu chuyến đi

**Phase:** P0 · **Actor:** Tourist · **Phụ thuộc:** F17

## Mục tiêu
Thu thập đủ ràng buộc để AI sinh lịch trình đúng: ai đi, đi bao lâu, bao nhiêu tiền, thích gì, cần lưu ý gì.

## Hai cách nhập (cùng ra một cấu trúc `TripRequest`)
1. **Biểu mẫu từng bước (wizard)** – cho người muốn kiểm soát.
2. **Ngôn ngữ tự nhiên** – vd. *"Gia đình 2 người lớn, 1 bé 2 tuổi, 4 ngày, 20 triệu, thích hải sản và biển, tránh đi bộ nhiều."* → Orchestrator Agent trích xuất (skill `S-parse-request`), hiển thị lại để người dùng xác nhận/sửa.

## Trường dữ liệu `TripRequest`
| Nhóm | Trường | Ghi chú |
|------|--------|---------|
| Thời gian | `start_date`, `end_date` (hoặc `num_days`), `arrival_time`, `departure_time`, `arrival_point` (sân bay/ga/khách sạn) | Giờ đến/đi quyết định ngày đầu/cuối rút gọn |
| Nhóm | `adults`, `children[]` (tuổi), `seniors`, `mobility_limited` | Trẻ < 6 tuổi → cờ `has_toddler` |
| Ngân sách | `budget_total` **hoặc** `budget_per_person_per_day`, `currency` | Quy đổi về VND; lưu tỉ giá lúc tạo |
| Lưu trú | `lodging_area` / `lodging_poi_id` (tùy chọn) | Làm điểm xuất phát/kết thúc mỗi ngày |
| Sở thích | `interests[]` ∈ {ẩm thực, nghỉ dưỡng, văn hóa, lịch sử, giải trí, check-in, khám phá địa phương, thiên nhiên, mua sắm} + trọng số 1–5 | |
| Phong cách | `pace` ∈ {thư thả, vừa, dày}; `transport` ∈ {taxi/Grab, xe máy, xe thuê, thuê tài xế, đi bộ}; `wake_time` | |
| Ràng buộc | `must_visit[]`, `must_avoid[]`, ăn chay/halal/dị ứng (`dietary[]`) | |
| Ngôn ngữ | `language` | Quyết định ngôn ngữ nội dung trả về |

## Quy tắc nghiệp vụ
- Bắt buộc tối thiểu: ngày/số ngày, số người, ngân sách (hoặc "không giới hạn"), ≥ 1 sở thích.
- Cảnh báo sớm nếu ngân sách quá thấp so với mức sàn (vd. < X VND/người/ngày) → gợi ý nâng/giảm yêu cầu.
- Hồ sơ du khách (sở thích hay dùng) được lưu → lần sau điền sẵn (bộ nhớ dài hạn của agent).
- Nhập ngôn ngữ tự nhiên không bao giờ tự tạo lịch trình trước khi người dùng xác nhận `TripRequest`.

## Dữ liệu
Bảng `trips`, `trip_members`, `tourist_profiles` (xem [CSDL](../architecture/02-thiet-ke-co-so-du-lieu.md)).

## API
`POST /trips` · `PATCH /trips/{id}` · `POST /trips/parse-request` (NL → TripRequest)

## Agent/Skill
Orchestrator → `S-parse-request`, `S-profile-memory`.

## Nghiệm thu
- [ ] Wizard hoàn thành < 90 giây.
- [ ] 10 câu NL mẫu (VI + EN) trích đúng ≥ 90% trường.
- [ ] Trường thiếu được hỏi lại thay vì đoán.
