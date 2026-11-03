import os
from pathlib import Path

from alembic import context
from sqlalchemy import create_engine, pool

DEFAULT_URL = "postgresql+psycopg://danangtrip:danangtrip@localhost:5433/danangtrip"


def database_url() -> str:
    return os.environ.get("DATABASE_URL", DEFAULT_URL)


def run_migrations_online() -> None:
    engine = create_engine(database_url(), poolclass=pool.NullPool)
    with engine.connect() as connection:
        context.configure(connection=connection, target_metadata=None)
        with context.begin_transaction():
            context.run_migrations()


if context.is_offline_mode():
    raise SystemExit("Offline mode không được hỗ trợ (migration chạy SQL thô).")
run_migrations_online()
