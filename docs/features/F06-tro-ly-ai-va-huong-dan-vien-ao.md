# F06 — Trợ lý AI & hướng dẫn viên ảo (Cultural Guide)

**Phase:** P0 (chat hỏi đáp có RAG) → P1 (nội dung văn hóa theo điểm, giọng nói) → P2 (Audio guide theo GPS)

## Mục tiêu
Giúp khách nước ngoài **hiểu văn hóa địa phương** để chuyến đi có ý nghĩa, và có người "đồng hành" trong suốt chuyến đi.

## Chức năng
1. **Chatbot du lịch** (P0): hỏi đáp tự do, có ngữ cảnh chuyến đi hiện tại. Ví dụ: *"Tối nay mặc gì đi chùa Linh Ứng?"*, *"Mì Quảng khác gì phở?"*, *"Tại sao cầu Rồng phun lửa?"*.
2. **Hướng dẫn viên ảo theo điểm** (P1): mỗi POI có thẻ *Câu chuyện – Lịch sử – Mẹo ứng xử – Món nên thử*; hiển thị trong lịch trình & thẻ POI. Đa ngôn ngữ.
3. **Audio guide** (P1→P2): TTS đọc thuyết minh; (P2) tự phát khi đến gần POI (geofence, opt-in), chế độ "Thổ Địa AI" – persona địa phương thân thiện.
4. **Văn hóa & ứng xử** (P0): thẻ "Cultural Tips" (trang phục chùa, tặng quà, mặc cả, tiền boa, giao thông…) xuất hiện trong lịch trình đúng bối cảnh.
5. **Gợi ý thay thế khi thời tiết xấu** (liên kết F07).
6. **Giọng nói** (P1): nhập/trả lời bằng giọng nói (STT/TTS).

## Kỹ thuật: RAG có kiểm soát
- Kho tri thức `knowledge_docs` (lịch sử, văn hóa, ẩm thực, lễ hội, mẹo) **do admin/biên tập viên duyệt**, kèm nguồn & ngôn ngữ gốc.
- Chunk + embedding (pgvector) → truy xuất top-k → LLM trả lời **chỉ dựa trên ngữ cảnh**, kèm trích dẫn nguồn; nếu không có → nói không biết, không bịa.
- Bản dịch: sinh theo yêu cầu & cache theo `(doc_id, lang)`.
- Guardrail: từ chối chủ đề ngoài du lịch Đà Nẵng nhẹ nhàng; không đưa ra tư vấn y tế/pháp lý; nội dung nhạy cảm tôn giáo trung lập.

## Quy tắc nghiệp vụ
- Câu trả lời có nút "Thêm vào lịch trình" khi nhắc tới POI có trong DB (liên kết bằng `poi_id`, không bằng tên tự do).
- Lưu lịch sử hội thoại gắn `trip_id` (xóa được); bộ nhớ ngữ cảnh rút gọn (summary) để tiết kiệm token.

## API
`POST /chat` (SSE streaming; body: `trip_id?`, `message`, `lang`) · `GET /pois/{id}/guide?lang=` · `POST /tts` (P1)

## Agent/Skill
**Cultural Guide Agent**: `S-rag-search`, `S-cultural-tips`, `S-translate`, `S-tts` (P1), `S-geofence-trigger` (P2).

## Nghiệm thu
- [ ] 30 câu hỏi mẫu: ≥ 90% đúng nguồn, 0 bịa đặt trên bộ "câu bẫy".
- [ ] Trả lời đúng ngôn ngữ người hỏi.
- [ ] Mỗi câu trả lời có thể truy vết nguồn.
