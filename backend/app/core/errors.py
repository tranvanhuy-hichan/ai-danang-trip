from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse


class AppError(Exception):
    """Lỗi nghiệp vụ có mã ổn định để app dịch sang 10 ngôn ngữ."""

    def __init__(self, code: str, message: str, status: int = 400, details: object | None = None):
        self.code, self.message, self.status, self.details = code, message, status, details


def _body(code: str, message: str, details: object | None = None) -> dict:
    return {"error": {"code": code, "message": message, "details": details}}


def install_error_handlers(app: FastAPI) -> None:
    @app.exception_handler(AppError)
    async def _app_error(_: Request, e: AppError) -> JSONResponse:
        return JSONResponse(status_code=e.status, content=_body(e.code, e.message, e.details))

    @app.exception_handler(RequestValidationError)
    async def _validation(_: Request, e: RequestValidationError) -> JSONResponse:
        fields = [{"field": ".".join(str(p) for p in err["loc"][1:]), "type": err["type"]} for err in e.errors()]
        return JSONResponse(status_code=422, content=_body("validation_error", "Invalid request", fields))
