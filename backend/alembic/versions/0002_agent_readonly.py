"""schema `agent` (view dữ liệu công khai) + role chỉ đọc `agent_ro` cho AI agent

Revision ID: 0002
Revises: 0001
"""
import os
from pathlib import Path

from alembic import op

revision = "0002"
down_revision = "0001"
branch_labels = None
depends_on = None

VIEWS_SQL = Path(__file__).resolve().parents[2] / "db" / "agent_views.sql"


def _password() -> str:
    pw = os.environ.get("AGENT_DB_PASSWORD", "")
    if not pw:
        if os.environ.get("ENV") == "prod":
            raise RuntimeError("AGENT_DB_PASSWORD chưa được cấu hình cho môi trường prod")
        pw = "agent_ro_dev"
    if "'" in pw:
        raise RuntimeError("AGENT_DB_PASSWORD không được chứa dấu nháy đơn")
    return pw


def upgrade() -> None:
    conn = op.get_bind()
    conn.exec_driver_sql(VIEWS_SQL.read_text(encoding="utf-8").replace("%", "%%"))
    # Tạo role nếu chưa có; luôn (đồng bộ lại) mật khẩu theo biến môi trường.
    conn.exec_driver_sql(
        f"""
        DO $$
        BEGIN
          IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'agent_ro') THEN
            CREATE ROLE agent_ro LOGIN PASSWORD '{_password()}';
          ELSE
            ALTER ROLE agent_ro LOGIN PASSWORD '{_password()}';
          END IF;
        END $$;
        """.replace("%", "%%")
    )
    conn.exec_driver_sql(
        """
        ALTER ROLE agent_ro SET default_transaction_read_only = on;
        ALTER ROLE agent_ro SET statement_timeout = '5s';
        ALTER ROLE agent_ro SET search_path = agent, public;
        REVOKE ALL ON SCHEMA public FROM agent_ro;
        GRANT USAGE ON SCHEMA public TO agent_ro;  -- chỉ để dùng kiểu/hàm PostGIS; không có SELECT bảng nào
        GRANT USAGE ON SCHEMA agent TO agent_ro;
        GRANT SELECT ON ALL TABLES IN SCHEMA agent TO agent_ro;
        """
    )
    conn.exec_driver_sql(f"GRANT CONNECT ON DATABASE {conn.exec_driver_sql('SELECT current_database()').scalar()} TO agent_ro")


def downgrade() -> None:
    conn = op.get_bind()
    conn.exec_driver_sql("DROP SCHEMA IF EXISTS agent CASCADE")
    conn.exec_driver_sql("DROP ROLE IF EXISTS agent_ro")
