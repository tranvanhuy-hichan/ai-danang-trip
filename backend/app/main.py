from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.core.config import get_settings
from app.core.errors import install_error_handlers
from app.modules.admin.router import router as admin_router
from app.modules.auth.router import router as auth_router
from app.modules.catalog.router import router as catalog_router
from app.modules.chat.router import router as chat_router
from app.modules.commerce.router import router as commerce_router
from app.modules.merchant.router import router as merchant_router
from app.modules.notifications.router import router as notifications_router
from app.modules.places.router import router as places_router
from app.modules.planner.router import router as planner_router
from app.modules.trips.router import router as trips_router
from app.modules.users.router import router as users_router


def create_app() -> FastAPI:
    settings = get_settings()
    app = FastAPI(title="DanangTrip AI API", version="0.1.0", docs_url="/docs" if settings.env != "prod" else None)

    origins = settings.cors_origin_list
    app.add_middleware(
        CORSMiddleware,
        allow_origins=origins,
        # dev: cho localhost và mạng LAN riêng (điện thoại thử qua Wi-Fi). Prod: đặt CORS_ORIGINS cụ thể.
        allow_origin_regex=None if origins else r"^https?://(localhost|127\.0\.0\.1|192\.168\.\d+\.\d+|10\.\d+\.\d+\.\d+|172\.(1[6-9]|2\d|3[01])\.\d+\.\d+)(:\d+)?$",
        allow_methods=["*"],
        allow_headers=["*"],
    )
    install_error_handlers(app)

    @app.get("/health")
    def health() -> dict:
        return {"status": "ok"}

    app.include_router(auth_router, prefix="/api/v1")
    app.include_router(users_router, prefix="/api/v1")
    app.include_router(chat_router, prefix="/api/v1")
    app.include_router(catalog_router, prefix="/api/v1")
    app.include_router(trips_router, prefix="/api/v1")
    app.include_router(places_router, prefix="/api/v1")
    app.include_router(notifications_router, prefix="/api/v1")
    app.include_router(admin_router, prefix="/api/v1")
    app.include_router(merchant_router, prefix="/api/v1")
    app.include_router(planner_router, prefix="/api/v1")
    app.include_router(commerce_router, prefix="/api/v1")
    return app


app = create_app()
