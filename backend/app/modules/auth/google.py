"""Xác minh Google ID token phía máy chủ.

Client (Flutter) lấy ID token từ Google, gửi lên `/auth/oauth/google`. Máy chủ KHÔNG tin bất cứ gì client nói về
danh tính — chỉ tin token đã được Google ký và có `aud` thuộc danh sách Client ID của chúng ta.
Không cần Client Secret cho luồng này.
"""
from dataclasses import dataclass

from google.auth.transport import requests as g_requests
from google.oauth2 import id_token as g_id_token

from app.core.config import get_settings
from app.core.errors import AppError


@dataclass(frozen=True)
class GoogleProfile:
    sub: str
    email: str
    email_verified: bool
    name: str | None
    picture: str | None


def verify_google_id_token(token: str) -> GoogleProfile:
    audiences = get_settings().google_audiences
    if not audiences:
        raise AppError("google_not_configured", "Google sign-in is not configured on the server", 503)
    try:
        info = g_id_token.verify_oauth2_token(token, g_requests.Request(), audience=audiences)
    except ValueError as e:  # chữ ký sai, hết hạn, aud/iss không khớp...
        raise AppError("invalid_google_token", "Invalid Google token", 401) from e
    return GoogleProfile(
        sub=info["sub"],
        email=(info.get("email") or "").lower(),
        email_verified=bool(info.get("email_verified")),
        name=info.get("name"),
        picture=info.get("picture"),
    )
