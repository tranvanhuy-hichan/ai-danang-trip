from collections.abc import Iterator

from sqlalchemy import create_engine
from sqlalchemy.engine import make_url
from sqlalchemy.orm import DeclarativeBase, Session, sessionmaker

from .config import get_settings

_engine = None
_SessionLocal = None


class Base(DeclarativeBase):
    pass


def _init() -> None:
    global _engine, _SessionLocal
    if _engine is None:
        url = make_url(get_settings().database_url)
        # Supabase transaction pooling cannot rely on prepared statements being bound to a client.
        connect_args = {"prepare_threshold": None} if url.drivername == "postgresql+psycopg" and url.port == 6543 else {}
        _engine = create_engine(url, pool_pre_ping=True, connect_args=connect_args)
        _SessionLocal = sessionmaker(bind=_engine, expire_on_commit=False)


def get_db() -> Iterator[Session]:
    _init()
    assert _SessionLocal is not None
    with _SessionLocal() as session:
        yield session
