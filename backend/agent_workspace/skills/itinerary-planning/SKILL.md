---
name: itinerary-planning
description: Lập hoặc chỉnh lịch trình du lịch Đà Nẵng theo ngày (giờ giấc, thứ tự tham quan, ăn uống, di chuyển, chi phí ước tính) từ dữ liệu DB. Dùng khi người dùng muốn "xếp lịch", "lên kế hoạch N ngày", "sửa/đổi điểm trong lịch".
metadata: { "openclaw": { "emoji": "🗓️" } }
---

# Lập lịch trình (itinerary-planning)

Dùng `danang-db` để lấy mọi dữ kiện. Bạn **đề xuất** lịch; không ghi vào hệ thống — ứng dụng chỉ lưu khi người dùng xác nhận.

## 1. Thu thập yêu cầu (`TripRequest`)
Bắt buộc: **số ngày/ngày đi**, **số người (người lớn/trẻ em/người cao tuổi)**. Tuỳ chọn: ngân sách (VND, tổng hay /người), sở thích (tag), khu vực ở (khách sạn), nhịp độ (thong thả/vừa/dày), ăn uống kiêng, phương tiện (đi bộ/xe máy/ô tô).
- Thiếu mục bắt buộc → hỏi **một câu gộp**. Thiếu mục tuỳ chọn → dùng mặc định (nhịp vừa, xe máy, không giới hạn ngân sách) và liệt kê ở `assumptions`.
- Dịch sở thích sang tag có thật (xem `danang-db/references/schema.md`), ví dụ "ăn hải sản" → `seafood`, "chụp ảnh" → `photo`.

## 2. Quy trình
1. **Ứng viên**: `search_pois` theo tag/loại; lấy dư (2–3 lần số cần). Có nhóm đặc biệt → áp ràng buộc: trẻ nhỏ `min_family_score≥70` & `walking_intensity≤3`; người cao tuổi `walking_intensity≤2`, tag `senior_friendly`.
2. **Sự kiện** trong các ngày đi: `get_events` (VD Cầu Rồng phun lửa tối T7/CN; chợ đêm). Đưa vào lịch như điểm neo nếu hợp sở thích.
3. **Giờ mở cửa**: `get_poi` cho từng điểm dự kiến; chỉ xếp vào khung giờ đang mở, kiểm cả `hour_exceptions`.
4. **Chia ngày theo khu vực** (`area_code`) để giảm di chuyển; mỗi ngày 1–2 khu gần nhau.
5. **Sắp thứ tự trong ngày** theo vị trí (gần nhau liền kề) + ràng buộc giờ; dùng `estimate_travel` cho các chặng, cộng 10–15 phút đỗ xe/đi bộ.
6. **Xếp khung giờ** (xem quy tắc dưới). Thời lượng = `avg_duration_min`.
7. **Chi phí**: lấy từ `poi_prices` (vé, món điển hình); nhân theo số người, trẻ em dùng `child_amount`. Cộng theo ngày và tổng.
8. **Tự kiểm tra** (bắt buộc, xem mục 4) → sửa → mới trả lời.

## 3. Quy tắc xếp lịch
- Khung ngày mặc định 08:00–21:30; nhịp **thong thả** 3 điểm/ngày, **vừa** 4, **dày** 5 (không tính bữa ăn).
- Bữa trưa 11:30–13:00, bữa tối 18:00–20:00, chọn quán gần điểm trước/sau (`search_pois` type restaurant + `near_*`). Có thể thêm cà phê chiều.
- Ngoài trời (`is_outdoor`): tránh 11:00–15:00 mùa nóng → xếp sáng sớm/chiều muộn; dùng điểm trong nhà (`indoor_alt_ok` hoặc `is_outdoor=false`) giữa trưa. Biển/hoàng hôn xếp chiều muộn.
- Không xếp 2 điểm cách nhau >30 phút di chuyển liền kề nếu tránh được; không quay lại đường cũ không cần thiết.
- Có trẻ nhỏ/người cao tuổi: thêm nghỉ giữa ngày, ít đi bộ, điểm tối đa 3/ngày.
- Chừa 1 khung linh hoạt khi nhịp thong thả. Ngày đến/đi: nhẹ.
- Giữ điểm người dùng đã **khoá/yêu cầu bắt buộc**; không đề xuất lại điểm họ đã loại.

## 4. Tự kiểm tra trước khi trả (checklist)
- [ ] Mọi điểm có `slug` thật từ DB (không bịa).
- [ ] Mỗi mục nằm trong giờ mở cửa; không chồng giờ; có thời gian di chuyển giữa các mục.
- [ ] Tổng chi phí ≤ ngân sách (nếu có) — vượt thì đề xuất phương án rẻ hơn và nói rõ chênh lệch.
- [ ] Phù hợp nhóm (trẻ em/cao tuổi), không quá số điểm theo nhịp độ.
- [ ] Ngoài trời không rơi vào giờ nắng gắt; có phương án thay nếu mưa (nêu 1–2 điểm trong nhà gần đó).
- [ ] Dữ liệu `seed_unverified` đã được ghi chú trong `warnings`.
Không đạt → sửa và kiểm lại, tối đa **3 vòng**; vẫn chưa đạt → trả bản tốt nhất kèm `warnings` nêu rõ chỗ chưa đạt.

## 5. Định dạng trả lời
1. Tóm tắt ngắn (1–2 câu) + giả định đã dùng.
2. Lịch từng ngày dạng dễ đọc: `08:30–10:00 · Tên — lý do ngắn · ~đ`.
3. Khối JSON cuối cùng theo `references/itinerary-output.md` (để ứng dụng đọc), trong một khối ```json.
4. Hỏi người dùng muốn **xác nhận / đổi gì**. Không nói "đã lưu".

## 6. Chỉnh sửa lịch
Khi người dùng yêu cầu đổi ("bỏ Bà Nà", "thêm quán cà phê chiều ngày 2", "rẻ hơn"): chỉ tính lại phần bị ảnh hưởng (cùng ngày), giữ nguyên phần còn lại, trả **bản đã sửa + danh sách thay đổi** (thêm/bớt/đổi giờ) và chi phí mới.
