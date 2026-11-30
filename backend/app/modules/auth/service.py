import uuid
from datetime import datetime, timedelta, timezone

from sqlalchemy import func, select, update
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.errors import AppError
from app.core.security import (
    create_access_token,
    create_action_token,
    decode_action_token,
    hash_password,
    hash_refresh_token,
    new_refresh_token,
    verify_password,
)

from . import google as google_mod
from .models import OAuthAccount, RefreshToken, TouristProfile, User
from .schemas import TokenOut, UserOut


def _now() -> datetime:
    return datetime.now(timezone.utc)


def to_user_out(u: User) -> UserOut:
    return UserOut(id=str(u.id), email=u.email, display_name=u.display_name, role=u.role,
                   language=u.language, avatar_url=u.avatar_url, is_guest=u.is_guest)


def _find_by_email(db: Session, email: str) -> User | None:
    return db.scalar(select(User).where(func.lower(User.email) == email.lower(), User.deleted_at.is_(None)))


def issue_tokens(db: Session, user: User, device: str | None = None) -> TokenOut:
    access, expires_in = create_access_token(str(user.id), user.role)
    raw, hashed = new_refresh_token()
    db.add(RefreshToken(user_id=user.id, token_hash=hashed, device=device,
                        expires_at=_now() + timedelta(days=get_settings().refresh_ttl_days)))
    user.last_login_at = _now()
    db.commit()
    return TokenOut(access_token=access, refresh_token=raw, expires_in=expires_in, user=to_user_out(user))


def _ensure_active(user: User) -> None:
    if user.status != "active":
        raise AppError("account_locked", "This account is locked", 403)


# ---- Đăng ký / đăng nhập --------------------------------------------------------
def register(db: Session, *, name: str, email: str, password: str, role: str, language: str) -> TokenOut:
    email = email.lower()
    if _find_by_email(db, email):
        raise AppError("email_taken", "An account with this email already exists", 409)
    user = User(email=email, password_hash=hash_password(password), role=role, display_name=name, language=language)
    db.add(user)
    db.flush()
    if role == "tourist":
        db.add(TouristProfile(user_id=user.id))
    return issue_tokens(db, user)


def login(db: Session, *, email: str, password: str) -> TokenOut:
    user = _find_by_email(db, email)
    # luôn chạy verify (kể cả khi không có user) để thời gian phản hồi không lộ email tồn tại
    ok = verify_password(password, user.password_hash if user else None)
    if not user or not ok:
        raise AppError("invalid_credentials", "Incorrect email or password", 401)
    _ensure_active(user)
    return issue_tokens(db, user)


def guest(db: Session, *, language: str) -> TokenOut:
    user = User(email=None, is_guest=True, role="tourist", language=language, display_name=None)
    db.add(user)
    db.flush()
    db.add(TouristProfile(user_id=user.id))
    return issue_tokens(db, user)


# ---- Refresh (xoay vòng + phát hiện dùng lại token cũ) -----------------------------
def refresh(db: Session, *, raw_token: str) -> TokenOut:
    row = db.scalar(select(RefreshToken).where(RefreshToken.token_hash == hash_refresh_token(raw_token)))
    if row is None:
        raise AppError("invalid_refresh_token", "Invalid refresh token", 401)
    if row.revoked_at is not None:
        # Token đã bị thu hồi mà vẫn được đem ra dùng -> nghi bị đánh cắp: thu hồi toàn bộ phiên của user này.
        db.execute(update(RefreshToken).where(RefreshToken.user_id == row.user_id, RefreshToken.revoked_at.is_(None))
                   .values(revoked_at=_now()))
        db.commit()
        raise AppError("invalid_refresh_token", "Invalid refresh token", 401)
    if row.expires_at <= _now():
        raise AppError("invalid_refresh_token", "Refresh token expired", 401)
    user = db.get(User, row.user_id)
    if user is None or user.deleted_at is not None:
        raise AppError("invalid_refresh_token", "Invalid refresh token", 401)
    _ensure_active(user)
    row.revoked_at = _now()
    return issue_tokens(db, user, device=row.device)


def logout(db: Session, *, raw_token: str) -> None:
    db.execute(update(RefreshToken).where(RefreshToken.token_hash == hash_refresh_token(raw_token),
                                          RefreshToken.revoked_at.is_(None)).values(revoked_at=_now()))
    db.commit()


# ---- Google ---------------------------------------------------------------------------
def login_with_google(db: Session, *, id_token: str, role: str, language: str) -> TokenOut:
    profile = google_mod.verify_google_id_token(id_token)
    if not profile.email or not profile.email_verified:
        raise AppError("google_email_unverified", "Google email is not verified", 401)

    link = db.scalar(select(OAuthAccount).where(OAuthAccount.provider == "google", OAuthAccount.provider_uid == profile.sub))
    if link:
        user = db.get(User, link.user_id)
    else:
        user = _find_by_email(db, profile.email)  # tài khoản email trùng -> liên kết (Google đã xác minh email)
        if user is None:
            user = User(email=profile.email, password_hash=None, role=role, display_name=profile.name,
                        avatar_url=profile.picture, language=language, email_verified_at=_now())
            db.add(user)
            db.flush()
            if role == "tourist":
                db.add(TouristProfile(user_id=user.id))
        db.add(OAuthAccount(user_id=user.id, provider="google", provider_uid=profile.sub))
        if user.email_verified_at is None:
            user.email_verified_at = _now()
    if user is None or user.deleted_at is not None:
        raise AppError("invalid_google_token", "Account not found", 401)
    _ensure_active(user)
    if not user.avatar_url and profile.picture:
        user.avatar_url = profile.picture
    return issue_tokens(db, user)


def get_user(db: Session, user_id: str) -> User | None:
    try:
        uid = uuid.UUID(user_id)
    except ValueError:
        return None
    user = db.get(User, uid)
    return user if user and user.deleted_at is None else None


def forgot_password(db: Session, *, email: str) -> str | None:
    user = _find_by_email(db, email)
    if user is None or user.status != "active":
        return None
    token = create_action_token(str(user.id), "reset_password", ttl_minutes=30)
    return token if get_settings().env != "prod" else None


def reset_password(db: Session, *, token: str, new_password: str) -> None:
    import jwt as pyjwt
    try:
        payload = decode_action_token(token, "reset_password")
    except pyjwt.InvalidTokenError as e:
        raise AppError("invalid_token", "Reset token is invalid or expired", 400) from e
    user = get_user(db, payload["sub"])
    if user is None:
        raise AppError("invalid_token", "Reset token is invalid or expired", 400)
    _ensure_active(user)
    user.password_hash = hash_password(new_password)
    db.execute(update(RefreshToken).where(RefreshToken.user_id == user.id, RefreshToken.revoked_at.is_(None)).values(revoked_at=_now()))
    db.commit()


def create_email_verification_token(user: User) -> str | None:
    if not user.email or user.email_verified_at is not None:
        return None
    token = create_action_token(str(user.id), "verify_email", ttl_minutes=60 * 24)
    return token if get_settings().env != "prod" else None


def verify_email(db: Session, *, token: str) -> None:
    import jwt as pyjwt
    try:
        payload = decode_action_token(token, "verify_email")
    except pyjwt.InvalidTokenError as e:
        raise AppError("invalid_token", "Verification token is invalid or expired", 400) from e
    user = get_user(db, payload["sub"])
    if user is None:
        raise AppError("invalid_token", "Verification token is invalid or expired", 400)
    if user.email_verified_at is None:
        user.email_verified_at = _now()
        db.commit()


def upgrade_guest(db: Session, *, user: User, name: str, email: str, password: str) -> TokenOut:
    if not user.is_guest:
        raise AppError("not_guest", "Only guest accounts can be upgraded", 400)
    email = email.lower()
    if _find_by_email(db, email):
        raise AppError("email_taken", "An account with this email already exists", 409)
    user.email = email
    user.password_hash = hash_password(password)
    user.display_name = name
    user.is_guest = False
    db.add(user)
    return issue_tokens(db, user)
