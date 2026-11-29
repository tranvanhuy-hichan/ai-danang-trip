from alembic import context
from sqlalchemy import create_engine, pool

from app.core.config import get_settings


def database_url() -> str:
    settings = get_settings()
    return settings.direct_url or settings.database_url


def run_migrations_online() -> None:
    engine = create_engine(database_url(), poolclass=pool.NullPool)
    with engine.connect() as connection:
        context.configure(connection=connection, target_metadata=None)
        with context.begin_transaction():
            context.run_migrations()


if context.is_offline_mode():
    raise SystemExit("Offline mode không được hỗ trợ (migration chạy SQL thô).")
run_migrations_online()
