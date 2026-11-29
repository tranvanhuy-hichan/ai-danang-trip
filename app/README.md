# App — DanangTrip AI (Flutter)

Khung ứng dụng cho du khách (Android / iOS / Web). Đăng nhập và chat gọi FastAPI. Các màn hình du lịch khác hiện dùng dữ liệu mẫu.

## Chạy
```bash
export PATH="$HOME/development/flutter/bin:$PATH"   # nếu Flutter cài ở đó
cd app
flutter pub get
flutter gen-l10n                 # sinh lib/l10n/app_localizations*.dart từ file .arb
flutter run -d chrome            # hoặc: flutter run (thiết bị/emulator)
flutter test && flutter analyze
```
Để thử Gemini, chọn **Dùng thử không cần tài khoản** để tạo phiên khách trên backend. Có thể chạy chat mẫu offline bằng `--dart-define=AUTO_GUEST=true --dart-define=DEMO_CHAT=true`.
Trỏ tới backend: `flutter run --dart-define=API_BASE_URL=http://localhost:8000/api/v1`
(Android emulator dùng `10.0.2.2` thay cho `localhost`).

## Đã có
| Phần | Nội dung |
|------|----------|
| Điều hướng | go_router, đăng nhập/guest chuyển hướng tự động, khung 4 tab như mẫu giao diện (Home · Explore · Trip · Me), Chat mở từ Home |
| F17 | Đăng nhập (giả lập), chế độ khách, chọn **10 ngôn ngữ** (lưu lại), tự theo ngôn ngữ máy |
| F01 | Wizard 3 bước: ai đi (người lớn/trẻ/xe đẩy) → ngày, ngân sách, sở thích, nhịp độ → xác nhận |
| F02 | Màn lịch trình theo ngày: giờ, chi phí, thanh ngân sách, **lý do AI chọn** (dữ liệu mẫu) |
| F08 | Feed khám phá: lưu ❤, thêm vào chuyến đi (snack bar), nhãn Sponsored / Verified |
| F06 | Hướng dẫn viên Gemini qua FastAPI, có chế độ demo offline |
| Nền | Theme sáng/tối, `Accept-Language` tự gắn trong Dio, repository interface + bản mock |

## Phong cách giao diện
Theo các app du lịch hiện nay (Airbnb/Klook/Traveloka): nền trắng, chữ đen/xám, **một màu nhấn xanh dương**, góc bo 6–8 px,
không đổ bóng/gradient (trừ lớp tối trên ảnh), **ảnh thật là chính** (`assets/images/`), font Be Vietnam Pro (có dấu tiếng Việt).
Token màu/bo góc ở `lib/core/theme/app_theme.dart`.
**Ảnh hiện là ảnh xem thử từ Wikimedia Commons (CC BY-SA / CC0)** — ghi công ở `assets/images/CREDITS.md`; nên thay bằng ảnh nhóm tự có.

## Chưa có (làm tiếp)
Sửa lịch kéo-thả (F03) · Bản đồ (F04, đã có `flutter_map`) · Ngân sách chi tiết (F05) · Đề xuất thích ứng thời tiết (F07) ·
Merchant/Admin Portal (Flutter Web) · gọi API thật · font Noto cho CJK/Thái · ảnh thật.

## Cấu trúc
```
lib/
├─ main.dart
├─ core/        api (Dio) · auth · l10n (10 ngôn ngữ) · router · theme
├─ data/        repositories.dart   # interface + Mock*; đổi sang Api* khi có backend
├─ features/    auth · home · explore · trip (wizard, lịch trình) · chat · profile
├─ shared/      models · widgets · format
└─ l10n/        app_*.arb (nguồn dịch) + file sinh tự động
```
Thêm chuỗi mới: sửa `app_en.arb` (mẫu) và cùng khóa ở 9 file còn lại, rồi `flutter gen-l10n`.
**Bản dịch ko/zh/ja/ru/fr/de/es/th là dịch máy** — nên nhờ người bản ngữ rà soát trước khi demo.

## Nối backend (bước kế tiếp)
Viết `ApiTripRepository`/`ApiFeedRepository` dùng `dioProvider`, đổi 2 provider trong `data/repositories.dart`;
thay `AuthController` bằng gọi `/auth/*`.
