# 01. Tổng quan hệ thống

## 1. Bối cảnh & vấn đề
Đà Nẵng là thành phố du lịch lớn, mỗi năm đón rất nhiều khách quốc tế và nội địa. Khách nước ngoài gặp các khó khăn:

1. **Không hiểu văn hóa địa phương** (lễ hội, tín ngưỡng, ẩm thực, phép tắc ứng xử) nên khó chọn điểm đến có ý nghĩa.
2. **Thông tin phân tán** (Google, TripAdvisor, mạng xã hội) và thường lệch ngôn ngữ, lỗi thời.
3. **Lịch trình tĩnh**: không tính đến thời tiết, sự kiện (vd. *cầu Rồng phun lửa/nước cuối tuần*, lễ hội pháo hoa, chợ đêm), đường đi, ngân sách, trẻ nhỏ/người lớn tuổi.
4. **Doanh nghiệp địa phương nhỏ** (quán ăn, homestay, làng nghề) khó tiếp cận đúng khách du lịch.

## 2. Giải pháp
**DanangTrip AI** = *Danang* + *Trip* + *AI*. Du khách mô tả nhu cầu bằng ngôn ngữ tự nhiên/biểu mẫu (số người, ngân sách, số ngày, sở thích, có em bé…). **AI Agent (OpenClaw)** đọc yêu cầu, gọi công cụ (CSDL địa điểm, bản đồ, thời tiết, sự kiện) và tính toán ra **lịch trình tối ưu**. Lịch trình có thể **sửa tay** hoặc **nhờ AI sửa**, và **tự thích ứng** khi thời tiết/sự kiện thay đổi.

Kết nối ba bên: **Du khách – Trí tuệ nhân tạo – Đối tác kinh doanh địa phương**.

## 3. Mục tiêu
| Mục tiêu | Đo lường (KPI đề xuất) |
|----------|------------------------|
| Cá nhân hóa | ≥ 80% lịch trình sinh ra được người dùng giữ lại ≥ 70% điểm |
| Tối ưu hành trình | Thời gian di chuyển/ngày giảm so với lịch xếp tay (đo trên bộ test) |
| Kiểm soát chi phí | Sai lệch dự toán so với chi tiêu thực ≤ 20% |
| Thích ứng thực tế | Phát hiện và đề xuất đổi lịch ≤ 1 phút sau khi có cảnh báo thời tiết/sự kiện |
| Quảng bá văn hóa | Mỗi lịch trình có ≥ 1 nội dung văn hóa/ngữ cảnh |
| Hệ sinh thái | Số đối tác đăng ký, lượt hiển thị/lượt thêm vào lịch trình |

## 4. Đối tượng sử dụng
| Vai trò | Mô tả | Cổng truy cập |
|---------|-------|---------------|
| **Tourist** | Du khách quốc tế/nội địa; hỗ trợ **10 ngôn ngữ**: VI, EN, KO, ZH (giản thể), JA, RU, FR, DE, ES, TH | App Flutter (Android/iOS) |
| **Merchant** | Nhà hàng, khách sạn, quán cà phê, điểm tham quan, làng nghề, nhà tổ chức tour/vé | Merchant Portal |
| **Admin** | Vận hành, kiểm duyệt, quản lý dữ liệu & sự kiện | Admin Portal |
| **System/Agent** | AI Agent chạy nền (cron, webhook) để chủ động đề xuất | Nội bộ |

## 5. Phân hệ & danh sách chức năng
| Phân hệ | Chức năng | Phase |
|---------|-----------|-------|
| Du khách | F01 Hồ sơ & thu thập nhu cầu · F02 Sinh lịch trình AI · F03 Chỉnh sửa lịch trình · F04 Bản đồ & điều hướng · F05 Ngân sách · F06 Trợ lý AI & hướng dẫn viên ảo · F07 Thích ứng thời tiết & sự kiện · F08 Bảng tin khám phá (Feed) · F14 Đặt vé online · F15 OCR hóa đơn · F16 Gia đình & Accessibility | P0–P2 |
| Đối tác | F09 Quản lý địa điểm (POI) · F10 Xác thực & uy tín · F11 Dashboard · F12 Ưu đãi/Voucher · F18 Quảng bá có trả phí (Sponsored) | P0–P2 |
| Quản trị | F13 Admin Portal · F17 Xác thực, phân quyền, đa ngôn ngữ (nền tảng) | P0–P1 |

Chi tiết: xem [features/](features/README.md).

## 6. Quy trình tổng quan
1. **Khởi tạo chuyến đi** → nhập ngân sách, ngày, số người, sở thích, điều kiện đặc biệt.
2. **AI phân tích nhu cầu** → kết hợp POI, thời tiết, sự kiện.
3. **Sinh lịch trình** → chọn điểm, xếp khung giờ, tối ưu tuyến.
4. **Cá nhân hóa** → sửa tay/nhờ AI thay thế.
5. **Đồng bộ bản đồ & theo dõi** → khoảng cách, thời gian, chi phí.
6. **Hỗ trợ khi du lịch** → cảnh báo thời tiết/sự kiện, hỏi đáp văn hóa, đặt vé.
7. **Đánh giá trải nghiệm** → ghi chi tiêu, đánh giá điểm, dữ liệu quay lại cải thiện gợi ý.

## 6b. Điểm khác biệt
1. **Personalized Tourism** – cá nhân hóa toàn bộ hành trình.
2. **Context-aware AI** – hiểu ngữ cảnh (thời tiết, sự kiện, địa phương), agent tự lập kế hoạch + dùng tool + chủ động.
3. **Smart Budget & Routing** – tối ưu tuyến đồng thời kiểm soát ngân sách.
4. **Local Business Ecosystem** – kết nối doanh nghiệp địa phương, lan tỏa văn hóa.
5. *(Bổ sung)* **Feed khám phá + Hướng dẫn viên ảo + Đặt vé** trong cùng một hành trình: xem → lưu → xếp lịch → đặt vé → đi.

## 7. Phạm vi
- **Trong phạm vi**: Đà Nẵng (mở rộng Hội An, Huế, Bà Nà, Sơn Trà, Ngũ Hành Sơn – các vùng lân cận trong ngày).
- **Ngoài phạm vi (giai đoạn đầu)**: đặt khách sạn/vé máy bay tích hợp sâu, thanh toán quốc tế đầy đủ, ứng dụng native.
- **Khả năng nhân rộng**: mô hình `[Địa phương]Trip AI` – schema có cột `destination_id` ngay từ đầu (multi-destination ready).

## 8. Rủi ro & giảm thiểu
| Rủi ro | Giảm thiểu |
|--------|-----------|
| AI "bịa" địa điểm/giờ mở cửa | Agent **chỉ chọn POI có trong DB**; LLM không được tạo POI; validator kiểm tra giờ mở cửa |
| Dữ liệu POI/sự kiện thiếu | Seed dữ liệu thủ công cho 30% đầu; merchant tự đăng ký; admin duyệt |
| Chi phí LLM | Cache, model nhỏ cho tác vụ đơn giản, giới hạn số lần regenerate |
| API thời tiết/bản đồ lỗi | Fallback + cache + degrade gracefully (lịch vẫn dùng được) |
| Thông tin văn hóa sai | RAG từ kho tri thức được admin duyệt, kèm nguồn |
| Quyền riêng tư (vị trí, ảnh hóa đơn) | Opt-in, mã hóa, xóa theo yêu cầu (xem kiến trúc hệ thống) |
| Thời gian 30% hạn chế | Cắt theo *vertical slice* (xem tài liệu 05) |
