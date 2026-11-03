import jwt
from fastapi import Depends
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from app.core.db import get_db
from app.core.errors import AppError
from app.core.security import decode_access_token

from . import service
from .models import User

_bearer = HTTPBearer(auto_error=False)


def current_user(creds: HTTPAuthorizationCredentials | None = Depends(_bearer), db: Session = Depends(get_db)) -> User:
    if creds is None:
        raise AppError("not_authenticated", "Authentication required", 401)
    try:
        payload = decode_access_token(creds.credentials)
    except jwt.ExpiredSignatureError as e:
        raise AppError("token_expired", "Access token expired", 401) from e
    except jwt.InvalidTokenError as e:
        raise AppError("invalid_token", "Invalid access token", 401) from e
    user = service.get_user(db, payload["sub"])
    if user is None:
        raise AppError("invalid_token", "Invalid access token", 401)
    if user.status != "active":
        raise AppError("account_locked", "This account is locked", 403)
    return user
