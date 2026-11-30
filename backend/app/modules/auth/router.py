from fastapi import APIRouter, Depends, Request
from sqlalchemy.orm import Session

from app.core.db import get_db
from app.core.ratelimit import login_limiter

from . import service
from .deps import current_user
from .models import User
from .schemas import (
    ForgotPasswordIn,
    GoogleIn,
    GuestIn,
    GuestUpgradeIn,
    LoginIn,
    RefreshIn,
    RegisterIn,
    ResetPasswordIn,
    TokenOut,
    VerifyEmailIn,
)

router = APIRouter(prefix="/auth", tags=["auth"])


def _ip(request: Request) -> str:
    return request.client.host if request.client else "unknown"


@router.post("/register", response_model=TokenOut, status_code=201)
def register(body: RegisterIn, db: Session = Depends(get_db)):
    return service.register(db, name=body.name, email=body.email, password=body.password, role=body.role, language=body.language)


@router.post("/login", response_model=TokenOut)
def login(body: LoginIn, request: Request, db: Session = Depends(get_db)):
    key = f"{_ip(request)}|{body.email.lower()}"
    login_limiter.check(key)
    out = service.login(db, email=body.email, password=body.password)
    login_limiter.reset(key)  # đăng nhập đúng -> xoá bộ đếm
    return out


@router.post("/refresh", response_model=TokenOut)
def refresh(body: RefreshIn, db: Session = Depends(get_db)):
    return service.refresh(db, raw_token=body.refresh_token)


@router.post("/logout", status_code=204)
def logout(body: RefreshIn, db: Session = Depends(get_db)):
    service.logout(db, raw_token=body.refresh_token)


@router.post("/guest", response_model=TokenOut, status_code=201)
def guest(body: GuestIn, db: Session = Depends(get_db)):
    return service.guest(db, language=body.language)


@router.post("/oauth/google", response_model=TokenOut)
def google(body: GoogleIn, db: Session = Depends(get_db)):
    return service.login_with_google(db, id_token=body.id_token, role=body.role, language=body.language)


@router.post("/forgot-password")
def forgot_password(body: ForgotPasswordIn, db: Session = Depends(get_db)):
    token = service.forgot_password(db, email=body.email)
    out: dict = {"status": "ok"}
    if token is not None:
        out["dev_token"] = token
    return out


@router.post("/reset-password", status_code=204)
def reset_password(body: ResetPasswordIn, db: Session = Depends(get_db)):
    service.reset_password(db, token=body.token, new_password=body.new_password)


@router.post("/resend-verification")
def resend_verification(user: User = Depends(current_user)):
    token = service.create_email_verification_token(user)
    out: dict = {"status": "ok"}
    if token is not None:
        out["dev_token"] = token
    return out


@router.post("/verify-email", status_code=204)
def verify_email(body: VerifyEmailIn, db: Session = Depends(get_db)):
    service.verify_email(db, token=body.token)


@router.post("/guest:upgrade", response_model=TokenOut)
def upgrade_guest(body: GuestUpgradeIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    return service.upgrade_guest(db, user=user, name=body.name, email=body.email, password=body.password)
