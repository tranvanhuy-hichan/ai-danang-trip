# Agent workspace

Thư mục này là "bộ não" khai báo của agent DanangTrip: persona, luật vận hành và các skill (hướng dẫn cho LLM).
Dùng định dạng workspace của OpenClaw (`AGENTS.md`, `SOUL.md`, `skills/<tên>/SKILL.md`) nên có thể nạp bằng
runtime tự viết trong backend **hoặc** trỏ OpenClaw vào đây.

```
agent_workspace/
├─ AGENTS.md          # luật vận hành + định tuyến intent → skill
├─ SOUL.md            # giọng điệu, giới hạn
└─ skills/
   ├─ danang-db/             # truy vấn DB qua MCP (schema.md, sql-cookbook.md)   ✅
   ├─ travel-qa/             # chatbot hỏi–đáp có trích nguồn                      ✅
   ├─ itinerary-planning/    # lập/sửa lịch (itinerary-output.md = JSON)           ✅
   └─ budget · weather-events · cultural-guide · merchant-matching   # bản nháp, thiết kế sau
```

Công cụ nằm ở `backend/agent_mcp/` (MCP server, chỉ đọc). Đăng ký vào OpenClaw: `make agent-mcp && make agent-setup`. Chạy thử: `make agent-ask Q="..."`.

**Phân vai:** SKILL.md = hướng dẫn cho LLM *khi nào/cách dùng* công cụ. Công cụ là **code Python xác định** trong `agent_mcp/`, không nằm ở đây. Xem `docs/architecture/03-kien-truc-agent.md`.

Thêm skill: tạo `skills/<tên>/SKILL.md` với frontmatter `name`, `description` (dòng mô tả quyết định khi nào skill được nạp).
