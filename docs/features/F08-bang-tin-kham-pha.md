# F08 — Bảng tin khám phá (Discovery Feed) & lưu vào hành trình

**Phase:** P0 (feed cơ bản + lưu) → P1 (cá nhân hóa, nội dung văn hóa ngắn) → P2 (UGC, video)

## Mục tiêu
Cho khách **lướt xem** địa điểm/trải nghiệm kiểu mạng xã hội (ảnh/video ngắn), thấy thích thì **lưu** và **thêm vào lịch trình** chỉ một chạm. Đồng thời là kênh phổ biến văn hóa.

## Chức năng
- **Thẻ feed** (cuộn dọc): ảnh/video, tên, khoảng cách, giá, rating, nhãn (đối tác uy tín, ưu đãi, sự kiện, *Sponsored*), 1 dòng "câu chuyện địa phương".
- **Loại thẻ**: Địa điểm (POI) · Trải nghiệm/Tour · Món ăn · **Văn hóa & lễ hội** (bài biên tập) · Sự kiện sắp diễn ra · Ưu đãi.
- **Hành động**: ❤ Lưu (vào "Bộ sưu tập"/Wishlist) · ➕ Thêm vào lịch trình (chọn ngày → AI gợi ý khung giờ phù hợp) · 🔗 Chia sẻ · "Ít thế này" (giảm gợi ý).
- **Lọc/Tìm**: theo chủ đề, khu vực, giá, "mở cửa bây giờ", "phù hợp gia đình".
- **Bộ sưu tập** của người dùng → được Planner dùng như *tín hiệu ưu tiên mạnh* khi sinh lịch.
- (P1) **Xếp hạng cá nhân hóa**: dựa trên sở thích, lưu/bỏ qua, ngữ cảnh (giờ, thời tiết, sự kiện, vị trí).
- (P2) Khách đăng ảnh/review (UGC) có kiểm duyệt.

## Xếp hạng feed (P1)
`score = w1·relevance(user,interest) + w2·freshness + w3·quality(rating, verified) + w4·context(weather,event,time) + w5·diversity − penalty(seen)`; thẻ *Sponsored* chèn theo quy tắc tần suất (≤ 1/6 thẻ) và gắn nhãn rõ (F18).

## Quy tắc nghiệp vụ
- Chỉ hiển thị nội dung `approved`.
- Thêm vào lịch trình đi qua cùng validator của F03 (cảnh báo nếu đóng cửa/vượt ngân sách).
- Ghi sự kiện tương tác (`feed_events`: impression, view, save, add_to_itinerary, skip) → phục vụ cá nhân hóa & dashboard merchant (F11).

## Dữ liệu
`feed_items`, `saved_items`, `collections`, `feed_events`, `content_articles`.

## API
`GET /feed?cursor&filters` · `POST /saved` · `DELETE /saved/{id}` · `POST /itineraries/{id}/items:from-saved` · `POST /feed/events`

## Agent/Skill
`S-rank-feed` (P1), `S-suggest-slot` (đề xuất vị trí chèn khi thêm vào lịch), `S-cultural-card` (tạo thẻ văn hóa).

## Nghiệm thu
- [ ] Cuộn vô hạn mượt, ảnh lazy-load.
- [ ] Lưu → hiện trong Bộ sưu tập → thêm vào lịch → lịch tự tính lại.
- [ ] Thẻ Sponsored luôn có nhãn.
