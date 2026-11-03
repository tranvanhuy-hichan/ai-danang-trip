#!/usr/bin/env bash
# Đăng ký agent DanangTrip + MCP đọc DB vào OpenClaw đang chạy trên máy. Chạy lại nhiều lần được.
#   scripts/openclaw-setup.sh          # MCP chạy trong Docker (mặc định): make agent-mcp trước
#   scripts/openclaw-setup.sh --stdio  # MCP chạy bằng stdio qua venv của backend. LƯU Ý: thử trên OpenClaw 2026.9.2 thì
#                                      # `mcp probe` OK nhưng lượt chạy agent báo "Connection closed" -> dùng HTTP.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AGENT="${AGENT_NAME:-danangtrip}"
MODEL="${AGENT_MODEL:-anthropic/claude-sonnet-5}"
MCP_NAME="danangtrip-db"
INCLUDE="db_schema,db_query,search_pois,get_poi,get_events,search_knowledge,estimate_travel"

set -a; [ -f "$ROOT/.env" ] && . "$ROOT/.env"; set +a
command -v openclaw >/dev/null || { echo "Không thấy lệnh openclaw" >&2; exit 1; }

# 1) Agent riêng, workspace = backend/agent_workspace (không đụng agent khác như `main`)
if openclaw agents list 2>/dev/null | grep -qE "^- ${AGENT}( |$)"; then
  echo "• agent '$AGENT' đã có"
else
  openclaw agents add "$AGENT" --workspace "$ROOT/backend/agent_workspace" --model "$MODEL" --non-interactive
fi

# 2) MCP server (gỡ mục cũ để cấu hình luôn khớp .env)
openclaw config unset "mcp.servers.${MCP_NAME}" >/dev/null 2>&1 || true
if [ "${1:-}" != "--stdio" ]; then
  : "${AGENT_MCP_TOKEN:?thiếu AGENT_MCP_TOKEN trong .env}"
  openclaw mcp add "$MCP_NAME" --url "http://127.0.0.1:${AGENT_MCP_PORT:-8765}/mcp" --transport streamable-http \
    --header "Authorization=Bearer ${AGENT_MCP_TOKEN}" --include "$INCLUDE" --parallel
else
  PY="$ROOT/backend/.venv/bin/python"
  [ -x "$PY" ] || { echo "Chưa có $PY — tạo venv và pip install -r backend/agent_mcp/requirements.txt" >&2; exit 1; }
  openclaw mcp add "$MCP_NAME" --command "$PY" --arg -m --arg agent_mcp --cwd "$ROOT/backend" \
    --env "AGENT_DATABASE_URL=${AGENT_DATABASE_URL:-postgresql://agent_ro:agent_ro_dev@localhost:5433/danangtrip}" \
    --include "$INCLUDE" --parallel
fi
openclaw mcp reload >/dev/null 2>&1 || true
echo "Xong. Thử: openclaw agent --agent $AGENT -m \"Gợi ý quán cà phê gần cầu Rồng\""
