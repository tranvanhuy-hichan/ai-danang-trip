from typing import Literal

from pydantic import BaseModel, EmailStr, Field, field_validator

# 10 ngôn ngữ được hỗ trợ (khớp bảng `languages`)
LANGUAGES = ("vi", "en", "ko", "zh-Hans", "ja", "ru", "fr", "de", "es", "th")
Language = Literal["vi", "en", "ko", "zh-Hans", "ja", "ru", "fr", "de", "es", "th"]
SignupRole = Literal["tourist", "merchant"]  # admin KHÔNG bao giờ tạo qua API công khai


class RegisterIn(BaseModel):
    name: str = Field(min_length=1, max_length=80)
    email: EmailStr
    password: str = Field(min_length=8, max_length=128)
    role: SignupRole = "tourist"
    language: Language = "en"

    @field_validator("name")
    @classmethod
    def _strip(cls, v: str) -> str:
        v = v.strip()
        if not v:
            raise ValueError("empty")
        return v


class LoginIn(BaseModel):
    email: EmailStr
    password: str = Field(min_length=1, max_length=128)


class RefreshIn(BaseModel):
    refresh_token: str = Field(min_length=10, max_length=200)


class GoogleIn(BaseModel):
    id_token: str = Field(min_length=20)
    role: SignupRole = "tourist"  # chỉ dùng khi tạo tài khoản mới
    language: Language = "en"


class GuestIn(BaseModel):
    language: Language = "en"


class UserOut(BaseModel):
    id: str
    email: str | None
    display_name: str | None
    role: str
    language: str
    avatar_url: str | None
    is_guest: bool


class TokenOut(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    expires_in: int
    user: UserOut


class UpdateMeIn(BaseModel):
    display_name: str | None = Field(default=None, min_length=1, max_length=80)
    language: Language | None = None


class ForgotPasswordIn(BaseModel):
    email: EmailStr


class ResetPasswordIn(BaseModel):
    token: str = Field(min_length=10)
    new_password: str = Field(min_length=8, max_length=128)


class VerifyEmailIn(BaseModel):
    token: str = Field(min_length=10)


class GuestUpgradeIn(BaseModel):
    name: str = Field(min_length=1, max_length=80)
    email: EmailStr
    password: str = Field(min_length=8, max_length=128)

    @field_validator("name")
    @classmethod
    def _strip(cls, v: str) -> str:
        v = v.strip()
        if not v:
            raise ValueError("empty")
        return v
