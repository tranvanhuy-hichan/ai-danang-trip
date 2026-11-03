from datetime import datetime, timedelta, timezone

import jwt
import pytest
from sqlalchemy import text

from app.core.config import get_settings
from app.core.errors import AppError
from app.modules.auth import google as google_mod
from app.modules.auth.google import GoogleProfile

from .conftest import TEST_DOMAIN, auth

API = "/api/v1"


def test_register_returns_tokens_and_me_works(client, make_user):
    body, out = make_user(name="  An Nguyen ", language="vi")
    assert out["user"]["email"] == body["email"]
    assert out["user"]["display_name"] == "An Nguyen"  # đã cắt khoảng trắng
    assert out["user"]["role"] == "tourist" and out["user"]["language"] == "vi"
    assert "password" not in str(out).lower()

    me = client.get(f"{API}/me", headers=auth(out["access_token"]))
    assert me.status_code == 200 and me.json()["email"] == body["email"]


def test_register_merchant_role(make_user):
    _, out = make_user(role="merchant")
    assert out["user"]["role"] == "merchant"


@pytest.mark.parametrize("bad", [
    {"password": "short"},
    {"email": "not-an-email"},
    {"role": "admin"},          # không cho tự tạo admin
    {"name": "   "},
    {"language": "xx"},
])
def test_register_validation(client, bad):
    body = {"name": "A", "email": f"v{TEST_DOMAIN}", "password": "correct-horse-1", **bad}
    r = client.post(f"{API}/auth/register", json=body)
    assert r.status_code == 422 and r.json()["error"]["code"] == "validation_error"


def test_register_duplicate_email_case_insensitive(client, make_user):
    body, _ = make_user()
    r = client.post(f"{API}/auth/register", json={**body, "email": body["email"].upper()})
    assert r.status_code == 409 and r.json()["error"]["code"] == "email_taken"


def test_login_success_and_failures_look_identical(client, make_user):
    body, _ = make_user()
    ok = client.post(f"{API}/auth/login", json={"email": body["email"], "password": body["password"]})
    assert ok.status_code == 200 and ok.json()["access_token"]

    wrong_pw = client.post(f"{API}/auth/login", json={"email": body["email"], "password": "wrong-password"})
    no_user = client.post(f"{API}/auth/login", json={"email": f"nobody{TEST_DOMAIN}", "password": "wrong-password"})
    assert wrong_pw.status_code == no_user.status_code == 401
    assert wrong_pw.json() == no_user.json()  # không lộ email có tồn tại hay không


def test_login_rate_limited(client, make_user):
    body, _ = make_user()
    for _ in range(10):
        assert client.post(f"{API}/auth/login", json={"email": body["email"], "password": "bad-password"}).status_code == 401
    r = client.post(f"{API}/auth/login", json={"email": body["email"], "password": body["password"]})
    assert r.status_code == 429 and r.json()["error"]["code"] == "too_many_attempts"


def test_locked_account_cannot_login(client, make_user, engine):
    body, _ = make_user()
    with engine.begin() as c:
        c.execute(text("UPDATE users SET status='locked' WHERE email=:e"), {"e": body["email"]})
    r = client.post(f"{API}/auth/login", json={"email": body["email"], "password": body["password"]})
    assert r.status_code == 403 and r.json()["error"]["code"] == "account_locked"


def test_refresh_rotates_and_reuse_revokes_everything(client, make_user):
    _, first = make_user()
    r1 = client.post(f"{API}/auth/refresh", json={"refresh_token": first["refresh_token"]})
    assert r1.status_code == 200
    second = r1.json()
    assert second["refresh_token"] != first["refresh_token"]

    # dùng lại token cũ (đã xoay vòng) -> bị từ chối
    replay = client.post(f"{API}/auth/refresh", json={"refresh_token": first["refresh_token"]})
    assert replay.status_code == 401
    # ...và phiên mới cũng bị thu hồi (nghi bị đánh cắp)
    after = client.post(f"{API}/auth/refresh", json={"refresh_token": second["refresh_token"]})
    assert after.status_code == 401


def test_logout_revokes_refresh_token(client, make_user):
    _, out = make_user()
    assert client.post(f"{API}/auth/logout", json={"refresh_token": out["refresh_token"]}).status_code == 204
    assert client.post(f"{API}/auth/refresh", json={"refresh_token": out["refresh_token"]}).status_code == 401


def test_refresh_with_garbage(client):
    r = client.post(f"{API}/auth/refresh", json={"refresh_token": "x" * 40})
    assert r.status_code == 401 and r.json()["error"]["code"] == "invalid_refresh_token"


def test_protected_endpoint_requires_valid_token(client, make_user):
    assert client.get(f"{API}/me").status_code == 401
    assert client.get(f"{API}/me", headers=auth("garbage")).json()["error"]["code"] == "invalid_token"

    _, out = make_user()
    s = get_settings()
    expired = jwt.encode({"sub": out["user"]["id"], "role": "tourist", "typ": "access",
                          "exp": datetime.now(timezone.utc) - timedelta(minutes=1)}, s.jwt_secret, algorithm="HS256")
    r = client.get(f"{API}/me", headers=auth(expired))
    assert r.status_code == 401 and r.json()["error"]["code"] == "token_expired"

    # refresh token không dùng được như access token
    assert client.get(f"{API}/me", headers=auth(out["refresh_token"])).status_code == 401


def test_guest_session(client):
    r = client.post(f"{API}/auth/guest", json={"language": "ko"})
    assert r.status_code == 201
    out = r.json()
    assert out["user"]["is_guest"] is True and out["user"]["email"] is None and out["user"]["language"] == "ko"
    assert client.get(f"{API}/me", headers=auth(out["access_token"])).json()["is_guest"] is True


def test_update_me(client, make_user):
    _, out = make_user()
    r = client.patch(f"{API}/me", headers=auth(out["access_token"]), json={"display_name": "Bao", "language": "ja"})
    assert r.status_code == 200 and r.json()["display_name"] == "Bao" and r.json()["language"] == "ja"
    bad = client.patch(f"{API}/me", headers=auth(out["access_token"]), json={"language": "zz"})
    assert bad.status_code == 422


# ---- Google -----------------------------------------------------------------------------
def _fake_google(monkeypatch, **over):
    profile = GoogleProfile(sub="g-sub-1", email=f"gg1{TEST_DOMAIN}", email_verified=True, name="Gia Google", picture="http://x/p.png")
    profile = GoogleProfile(**{**profile.__dict__, **over})
    monkeypatch.setattr(google_mod, "verify_google_id_token", lambda token: profile)
    return profile


def test_google_not_configured_returns_503(client, monkeypatch):
    monkeypatch.setattr(get_settings(), "google_client_ids", "")  # độc lập với .env của máy
    r = client.post(f"{API}/auth/oauth/google", json={"id_token": "t" * 30})
    assert r.status_code == 503 and r.json()["error"]["code"] == "google_not_configured"


def test_google_invalid_token(client, monkeypatch):
    def boom(token):
        raise AppError("invalid_google_token", "Invalid Google token", 401)
    monkeypatch.setattr(google_mod, "verify_google_id_token", boom)
    r = client.post(f"{API}/auth/oauth/google", json={"id_token": "t" * 30})
    assert r.status_code == 401 and r.json()["error"]["code"] == "invalid_google_token"


def test_google_creates_user_then_reuses_it(client, monkeypatch):
    p = _fake_google(monkeypatch)
    first = client.post(f"{API}/auth/oauth/google", json={"id_token": "t" * 30, "role": "merchant", "language": "fr"})
    assert first.status_code == 200
    u = first.json()["user"]
    assert u["email"] == p.email and u["display_name"] == "Gia Google" and u["role"] == "merchant" and u["language"] == "fr"

    again = client.post(f"{API}/auth/oauth/google", json={"id_token": "t" * 30})
    assert again.json()["user"]["id"] == u["id"]  # cùng tài khoản, không tạo mới


def test_google_links_existing_email_account(client, make_user, monkeypatch):
    body, existing = make_user(email=f"gg1{TEST_DOMAIN}")
    _fake_google(monkeypatch)
    r = client.post(f"{API}/auth/oauth/google", json={"id_token": "t" * 30})
    assert r.status_code == 200 and r.json()["user"]["id"] == existing["user"]["id"]
    # mật khẩu cũ vẫn dùng được
    assert client.post(f"{API}/auth/login", json={"email": body["email"], "password": body["password"]}).status_code == 200


def test_google_unverified_email_rejected(client, monkeypatch):
    _fake_google(monkeypatch, email_verified=False)
    r = client.post(f"{API}/auth/oauth/google", json={"id_token": "t" * 30})
    assert r.status_code == 401 and r.json()["error"]["code"] == "google_email_unverified"


def test_google_only_account_cannot_password_login(client, monkeypatch):
    p = _fake_google(monkeypatch)
    client.post(f"{API}/auth/oauth/google", json={"id_token": "t" * 30})
    r = client.post(f"{API}/auth/login", json={"email": p.email, "password": "anything-at-all"})
    assert r.status_code == 401
