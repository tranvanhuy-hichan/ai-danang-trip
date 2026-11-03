import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, text

from app.core.config import get_settings
from app.core.ratelimit import login_limiter
from app.main import app

TEST_DOMAIN = "@test.danangtrip"


@pytest.fixture(scope="session")
def engine():
    return create_engine(get_settings().database_url)


@pytest.fixture()
def client(engine):
    login_limiter.clear()
    with TestClient(app) as c:
        yield c
    # dọn dữ liệu test (khoá ngoại ON DELETE CASCADE lo phần phụ thuộc)
    with engine.begin() as conn:
        conn.execute(text("DELETE FROM users WHERE email LIKE :p OR (is_guest AND display_name IS NULL AND created_at > now() - interval '5 minutes')"),
                     {"p": f"%{TEST_DOMAIN}"})


@pytest.fixture()
def make_user(client):
    counter = {"n": 0}

    def _make(**over):
        counter["n"] += 1
        body = {"name": "Test User", "email": f"u{counter['n']}-{id(counter)}{TEST_DOMAIN}", "password": "correct-horse-1", "role": "tourist", "language": "en", **over}
        r = client.post("/api/v1/auth/register", json=body)
        assert r.status_code == 201, r.text
        return body, r.json()

    return _make


def auth(token: str) -> dict:
    return {"Authorization": f"Bearer {token}"}
