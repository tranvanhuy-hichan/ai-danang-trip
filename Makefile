# Docker helpers. Chạy `make help` để xem danh sách lệnh.
COMPOSE      := docker compose
PROD         := $(COMPOSE) --profile prod
SERVICE      ?=

.DEFAULT_GOAL := help
.PHONY: help dev dev-down up build down restart logs ps migrate seed shell-backend psql clean

help: ## Hiện danh sách lệnh
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN{FS=":.*?## "}{printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2}'

dev: ## Chạy db + redis cho môi trường dev
	$(COMPOSE) up -d --wait db redis

dev-down: ## Tắt db + redis (giữ dữ liệu)
	$(COMPOSE) down

up: ## Build và chạy toàn bộ prod (backend, web, cloudflared, db, redis)
	$(PROD) up -d --build

build: ## Chỉ build image (SERVICE=backend|web để chọn)
	$(PROD) build $(SERVICE)

down: ## Tắt toàn bộ prod (giữ dữ liệu)
	$(PROD) down

restart: ## Restart (SERVICE=... để chọn)
	$(PROD) restart $(SERVICE)

logs: ## Xem log (SERVICE=... để chọn)
	$(PROD) logs -f --tail=100 $(SERVICE)

ps: ## Trạng thái container
	$(PROD) ps

migrate: ## Chạy alembic migration trong backend
	$(PROD) exec backend alembic upgrade head

seed: ## Nạp dữ liệu mẫu
	$(PROD) exec backend python db/seed/seed.py

shell-backend: ## Shell vào container backend
	$(PROD) exec backend sh

psql: ## Mở psql vào database
	$(COMPOSE) exec db sh -c 'psql -U "$$POSTGRES_USER" -d "$$POSTGRES_DB"'

clean: ## Tắt và XOÁ volume dữ liệu (mất DB!)
	@read -p "Xoá toàn bộ dữ liệu DB? [y/N] " a && [ "$$a" = y ] && $(PROD) down -v

# --- Gemini + công cụ đọc DB ---
export Q
.PHONY: agent-db agent-mcp agent-setup agent-ask agent-chat agent-test
agent-db: ## Áp migration tạo schema `agent` + role agent_ro (DB dev ở localhost)
	cd backend && set -a && . ../.env && set +a && .venv/bin/alembic upgrade head

agent-mcp: ## Chạy MCP server trong Docker (HTTP + Bearer token)
	$(COMPOSE) --profile agent up -d --build agent-mcp

agent-setup: ## Kiểm tra cấu hình Gemini và công cụ đọc DB
	cd backend && .venv/bin/python -m agent_mcp.gemini --check

agent-ask: ## Hỏi Gemini: make agent-ask Q="Quán cà phê gần cầu Rồng?"
	cd backend && .venv/bin/python -m agent_mcp.gemini --message="$$Q"

agent-chat: ## Hỏi đáp nhiều lượt trong cùng phiên
	cd backend && .venv/bin/python -m agent_mcp.gemini --interactive

agent-test: ## Thử nhanh các tool MCP (không cần Gemini)
	cd backend && .venv/bin/python -m agent_mcp.selftest
