"""initial schema (PostGIS + pgvector)

Revision ID: 0001
Revises:
"""
from pathlib import Path

from alembic import op

revision = "0001"
down_revision = None
branch_labels = None
depends_on = None

SCHEMA_SQL = Path(__file__).resolve().parents[2] / "db" / "schema.sql"


def upgrade() -> None:
    # psycopg coi "%" là placeholder -> escape
    sql = SCHEMA_SQL.read_text(encoding="utf-8").replace("%", "%%")
    op.get_bind().exec_driver_sql(sql)


def downgrade() -> None:
    # Xóa bảng/hàm do schema tạo; giữ extension (và bảng của extension) cùng alembic_version.
    op.get_bind().exec_driver_sql(
        """
        DO $$
        DECLARE r record;
        BEGIN
            FOR r IN
                SELECT c.relname
                FROM pg_class c
                JOIN pg_namespace n ON n.oid = c.relnamespace
                WHERE n.nspname = 'public' AND c.relkind = 'r'
                  AND c.relname <> 'alembic_version'
                  AND NOT EXISTS (SELECT 1 FROM pg_depend d WHERE d.objid = c.oid AND d.deptype = 'e')
            LOOP
                EXECUTE format('DROP TABLE IF EXISTS %I CASCADE', r.relname);
            END LOOP;
        END $$;
        DROP FUNCTION IF EXISTS set_updated_at() CASCADE;
        """.replace("%", "%%")
    )
