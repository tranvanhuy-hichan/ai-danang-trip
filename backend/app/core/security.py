import hashlib
import secrets
from datetime import datetime, timedelta, timezone

import jwt
from argon2 import PasswordHasher
from argon2.exceptions import InvalidHashError, VerificationError, VerifyMismatchError

from .config import get_settings

_hasher = PasswordHasher()
# Băm giả để thời gian xử lý như nhau dù email có tồn tại hay không (chống dò tài khoản bằng thời gian)
_DUMMY_HASH = _hasher.hash("dummy-password-for-timing")


def hash_password(password: str) -> str:
    return _hasher.hash(password)


def verify_password(password: str, password_hash: str | None) -> bool:
    try:
        return _hasher.verify(password_hash or _DUMMY_HASH, password) and password_hash is not None
    except (VerifyMismatchError, VerificationError, InvalidHashError):
        return False


def create_access_token(user_id: str, role: str) -> tuple[str, int]:
    s = get_settings()
    now = datetime.now(timezone.utc)
    exp = now + timedelta(minutes=s.access_ttl_minutes)
    token = jwt.encode({"sub": user_id, "role": role, "typ": "access", "iat": now, "exp": exp}, s.jwt_secret, algorithm="HS256")
    return token, s.access_ttl_minutes * 60


def decode_access_token(token: str) -> dict:
    payload = jwt.decode(token, get_settings().jwt_secret, algorithms=["HS256"], options={"require": ["exp", "sub"]})
    if payload.get("typ") != "access":
        raise jwt.InvalidTokenError("wrong token type")
    return payload


def new_refresh_token() -> tuple[str, str]:
    """(token gửi cho client, hash lưu DB). DB không bao giờ giữ token gốc."""
    raw = secrets.token_urlsafe(48)
    return raw, hash_refresh_token(raw)


def hash_refresh_token(raw: str) -> str:
    return hashlib.sha256(raw.encode()).hexdigest()


def create_action_token(user_id: str, purpose: str, ttl_minutes: int = 30) -> str:
    s = get_settings()
    now = datetime.now(timezone.utc)
    exp = now + timedelta(minutes=ttl_minutes)
    return jwt.encode({"sub": user_id, "typ": purpose, "iat": now, "exp": exp}, s.jwt_secret, algorithm="HS256")


def decode_action_token(token: str, purpose: str) -> dict:
    payload = jwt.decode(token, get_settings().jwt_secret, algorithms=["HS256"], options={"require": ["exp", "sub"]})
    if payload.get("typ") != purpose:
        raise jwt.InvalidTokenError("wrong token type")
    return payload
