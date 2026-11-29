from functools import lru_cache

from pydantic import SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    # Đọc .env ở thư mục gốc dự án (và backend/ nếu có); biến môi trường thật luôn ưu tiên hơn file.
    model_config = SettingsConfigDict(env_file=(".env", "../.env"), extra="ignore")

    gemini_api_key: SecretStr = SecretStr("")
    gemini_model: str = ""

    env: str = "dev"  # dev | prod
    database_url: str = "postgresql+psycopg://danangtrip:danangtrip@localhost:5433/danangtrip"

    direct_url: str = ""  # DSN phiên cho Alembic khi runtime dùng transaction pooler.

    # JWT. BẮT BUỘC đổi ở prod (python -c "import secrets; print(secrets.token_urlsafe(48))")
    jwt_secret: str = "dev-only-secret-change-me-dev-only-secret-change-me"
    access_ttl_minutes: int = 15
    refresh_ttl_days: int = 30

    # Đăng nhập Google: danh sách Client ID hợp lệ (Web + Android + iOS), phân tách bằng dấu phẩy.
    google_client_ids: str = ""

    # Cloudinary: chỉ dùng phía server để ký upload ảnh (app tải thẳng lên Cloudinary, không giữ secret).
    cloudinary_cloud_name: str = ""
    cloudinary_api_key: str = ""
    cloudinary_api_secret: SecretStr = SecretStr("")

    # CORS: mặc định cho phép localhost mọi cổng (dev). Prod: đặt CORS_ORIGINS="https://app.example.com"
    cors_origins: str = ""

    @property
    def google_audiences(self) -> list[str]:
        return [x.strip() for x in self.google_client_ids.split(",") if x.strip()]

    @property
    def cors_origin_list(self) -> list[str]:
        return [x.strip() for x in self.cors_origins.split(",") if x.strip()]


@lru_cache
def get_settings() -> Settings:
    s = Settings()
    if s.env == "prod" and s.jwt_secret.startswith("dev-only"):
        raise RuntimeError("JWT_SECRET chưa được cấu hình cho môi trường prod")
    return s
