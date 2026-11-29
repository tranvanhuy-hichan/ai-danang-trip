# Agent workspace

Thư mục này là "bộ não" khai báo của agent DanangTrip: persona, luật vận hành và các skill (hướng dẫn cho LLM).
Gemini CLI nạp persona, luật vận hành và hướng dẫn tra cứu, hỏi đáp, lập lịch trong thư mục này.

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

Công cụ nằm ở `backend/agent_mcp/` (MCP server, chỉ đọc). Chạy `make agent-setup` để kiểm tra cấu hình và `make agent-ask Q="..."` để hỏi Gemini.

**Phân vai:** SKILL.md = hướng dẫn cho LLM *khi nào/cách dùng* công cụ. Công cụ là **code Python xác định** trong `agent_mcp/`, không nằm ở đây. Xem `docs/architecture/03-kien-truc-agent.md`.

Để thêm skill, tạo `skills/<tên>/SKILL.md` và thêm tên skill vào danh sách nạp trong `agent_mcp/gemini.py`.
