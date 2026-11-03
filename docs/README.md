# DanangTrip AI — Tài liệu hệ thống

> *Plan Smart – Travel Better.* Nền tảng du lịch thông minh ứng dụng AI Agent (OpenClaw) cho Đà Nẵng.
> Nhóm: Trần Văn Huy · Trần Thế Tài · Quê Định Anh Tú — DevFest 2026.

Nguồn gốc: `DanangTrip_MoTaHeThong.pdf` (hồ sơ mô tả ban đầu) + bổ sung của nhóm (feed khám phá, hướng dẫn viên ảo, đặt vé online, sự kiện địa phương).

## Mục lục

| # | Tài liệu | Nội dung |
|---|----------|----------|
| 1 | [01-tong-quan.md](01-tong-quan.md) | Bài toán, mục tiêu, người dùng, giá trị khác biệt, phạm vi, rủi ro |
| 2 | [features/](features/README.md) | Mô tả chi tiết từng chức năng (mỗi chức năng 1 file) |
| 3 | [architecture/01-kien-truc-he-thong.md](architecture/01-kien-truc-he-thong.md) | Kiến trúc tổng thể, tech stack, luồng dữ liệu, bảo mật, triển khai |
| 4 | [architecture/02-thiet-ke-co-so-du-lieu.md](architecture/02-thiet-ke-co-so-du-lieu.md) | Thiết kế CSDL (ERD, bảng, index, PostGIS, pgvector) |
| 5 | [architecture/03-kien-truc-agent.md](architecture/03-kien-truc-agent.md) | Multi-agent OpenClaw: agent, skill, tool, bộ nhớ, guardrail |
| 6 | [architecture/04-api-spec.md](architecture/04-api-spec.md) | Danh sách API chính |
| 7 | [05-ke-hoach-trien-khai-30-phan-tram.md](05-ke-hoach-trien-khai-30-phan-tram.md) | **Phạm vi 30% được phép làm trước**, backlog, tiêu chí nghiệm thu, demo |
| 8 | [06-giao-dien.md](06-giao-dien.md) | Wireframe giao diện cơ bản cho từng chức năng (du khách, đối tác, admin) |
| 9 | [07-api-chua-noi.md](07-api-chua-noi.md) | **Checklist** chức năng mới có giao diện demo, chưa nối backend API (tick khi làm xong) |
| 10 | [architecture/05-dac-ta-co-che-agent.pdf](architecture/05-dac-ta-co-che-agent.pdf) | **Đặc tả cơ chế AI agent đang chạy**: OpenClaw + MCP đọc DB, skill, bảo mật, triển khai, hạn chế đã biết (5 trang) |

## Stack đã chốt
**Backend:** Python 3.12 + FastAPI · PostgreSQL/PostGIS/pgvector · Redis · OpenClaw agents.
**App:** Flutter (mobile + web cho Merchant/Admin Portal).
**Ngôn ngữ:** 10 ngôn ngữ — vi, en, ko, zh-Hans, ja, ru, fr, de, es, th (chi tiết ở [F17](features/F17-xac-thuc-phan-quyen-da-ngon-ngu.md)).

## Quy ước
- Ưu tiên: **P0** = bắt buộc cho phần 30% / MVP; **P1** = giai đoạn 2; **P2** = giai đoạn 3.
- Mã chức năng `F01…F17`; mã tác nhân `A-…`; mã skill `S-…`.
- Mục ghi "**Giả định**" là quyết định của nhóm cần xác nhận lại với ban tổ chức.
