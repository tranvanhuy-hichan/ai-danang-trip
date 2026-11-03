# F17 — Xác thực, phân quyền, đa ngôn ngữ (nền tảng)

**Phase:** P0 · **Actor:** Tất cả

## Xác thực
- Đăng ký/đăng nhập: email + mật khẩu, **Google/Apple login** (khách quốc tế), magic link (P1).
- **Chế độ khách (guest)**: dùng thử tạo lịch không cần tài khoản (lưu bằng token cục bộ), nhắc đăng ký để lưu → giảm ma sát cho du khách.
- JWT access (ngắn) + refresh token (xoay vòng, lưu httpOnly cookie); đăng xuất mọi thiết bị.
- Rate limit, khóa tạm khi đăng nhập sai nhiều lần; xác minh email.

## Phân quyền (RBAC + ownership)
| Role | Quyền chính |
|------|-------------|
| `tourist` | CRUD chuyến đi/lịch của mình, chat, lưu feed |
| `merchant` | CRUD POI/voucher/vé **của mình**, xem thống kê của mình |
| `admin` (`super_admin`, `moderator`, `content_editor`, `analyst`) | Theo bảng ở F13 |
Mọi truy cập tài nguyên kiểm tra `owner_id` ở tầng service (không chỉ ở UI).

## Đa ngôn ngữ (i18n)
- **10 ngôn ngữ bắt buộc** (chọn theo nhóm khách đến Đà Nẵng nhiều; **Giả định**, chốt lại theo số liệu khách thực tế):

| # | Mã | Ngôn ngữ | Ghi chú |
|---|----|----------|---------|
| 1 | `vi` | Tiếng Việt | Ngôn ngữ gốc |
| 2 | `en` | English | Ngôn ngữ trung gian/dự phòng |
| 3 | `ko` | 한국어 (Hàn) | Thị trường khách lớn nhất Đà Nẵng |
| 4 | `zh-Hans` | 简体中文 (Trung giản thể) | |
| 5 | `ja` | 日本語 (Nhật) | |
| 6 | `ru` | Русский (Nga) | |
| 7 | `fr` | Français (Pháp) | |
| 8 | `de` | Deutsch (Đức) | |
| 9 | `es` | Español (Tây Ban Nha) | |
| 10 | `th` | ไทย (Thái) | Thêm `zh-Hant` nếu cần ở P2 |

- **Lộ trình**: P0 = `vi`, `en` đầy đủ UI + nội dung; 8 ngôn ngữ còn lại P0 có UI (ARB) + nội dung **dịch máy bằng LLM** (đánh nhãn "dịch tự động"), P1 rà soát bản dịch cho nội dung quan trọng.
- **Kiến trúc i18n**: UI dùng ARB của Flutter (`app_<locale>.arb`), `en` là bản mẫu; thiếu khóa → fallback `en`. Một biến `SUPPORTED_LANGUAGES` dùng chung cho backend và app.
- **Nội dung**: bảng `*_translations` (poi, article, knowledge); thiếu bản dịch → dịch máy bằng LLM, cache theo `(id, lang)`, merchant/admin có thể sửa tay (cờ `is_machine=false`).
- **Agent** (chat, narration, tips) trả lời theo `user.language`; địa danh giữ tên gốc + phiên âm/romanization; nhập văn bản ở bất kỳ ngôn ngữ nào đều hiểu (tự nhận diện).
- **RAG đa ngôn ngữ**: dùng embedding đa ngôn ngữ để hỏi bằng ngôn ngữ nào cũng truy xuất được tri thức gốc VI/EN, rồi dịch câu trả lời.
- **Font & layout**: bộ font hỗ trợ CJK/Cyrillic/Thai (Noto Sans); không hard-code độ dài chuỗi; không dùng ảnh chứa chữ.
- **TTS/STT** (audio guide, F06): kiểm tra hỗ trợ giọng cho cả 10 ngôn ngữ.
- **OCR hóa đơn** (F15): chủ yếu hóa đơn VI/EN; không phụ thuộc ngôn ngữ UI.
- Định dạng ngày/giờ/tiền theo locale; múi giờ `Asia/Ho_Chi_Minh` cho dữ liệu lịch.

## Quyền riêng tư & tuân thủ
- Đồng ý (consent) rõ ràng cho: vị trí, thông báo, lưu ảnh hóa đơn, dùng dữ liệu cá nhân hóa.
- Xuất/xóa dữ liệu theo yêu cầu (GDPR-style, Nghị định 13/2023/NĐ-CP của Việt Nam).
- Không gửi dữ liệu định danh vào prompt LLM khi không cần (PII scrubbing).

## API
`POST /auth/register|login|refresh|logout` · `POST /auth/oauth/{provider}` · `GET/PATCH /me` · `DELETE /me` (xóa tài khoản) · `GET /me/export`

## Nghiệm thu
- [ ] Merchant A không đọc/sửa được POI của B (test tự động).
- [ ] Đổi ngôn ngữ UI + nội dung lịch trình đổi theo, với đủ 10 ngôn ngữ (không lỗi font, không tràn layout).
- [ ] Hỏi chatbot bằng từng ngôn ngữ → trả lời đúng ngôn ngữ đó.
- [ ] Guest chuyển thành user giữ nguyên lịch đã tạo.
