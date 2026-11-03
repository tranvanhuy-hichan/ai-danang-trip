from fastapi import APIRouter, Depends, Request
from sqlalchemy.orm import Session

from app.core.db import get_db
from app.core.ratelimit import login_limiter

from . import service
from .schemas import GoogleIn, GuestIn, LoginIn, RefreshIn, RegisterIn, TokenOut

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
