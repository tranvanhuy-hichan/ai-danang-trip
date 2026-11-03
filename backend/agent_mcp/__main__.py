"""Chạy: python -m agent_mcp            (stdio — OpenClaw chạy trực tiếp)
        python -m agent_mcp --http     (streamable HTTP + Bearer token — dùng trong Docker)"""
import os
import sys

from .server import mcp


def main() -> None:
    if "--http" not in sys.argv:
        mcp.run(transport="stdio")
        return
    import hmac

    import uvicorn
    from starlette.responses import JSONResponse

    token = os.environ.get("AGENT_MCP_TOKEN", "")
    if not token:
        sys.exit("AGENT_MCP_TOKEN bắt buộc khi chạy --http")
    app = mcp.streamable_http_app()

    async def guarded(scope, receive, send):
        if scope["type"] == "http" and scope["path"] != "/health":
            got = dict(scope["headers"]).get(b"authorization", b"").decode()
            if not hmac.compare_digest(got, f"Bearer {token}"):
                await JSONResponse({"error": "unauthorized"}, status_code=401)(scope, receive, send)
                return
        if scope["type"] == "http" and scope["path"] == "/health":
            await JSONResponse({"ok": True})(scope, receive, send)
            return
        await app(scope, receive, send)

    uvicorn.run(guarded, host="0.0.0.0", port=int(os.environ.get("PORT", "8765")), log_level="warning")


main()
