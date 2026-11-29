"""Chạy trợ lý DanangTrip qua Gemini Developer API và công cụ chỉ đọc."""
import argparse
import asyncio
import json
import os
import re
from datetime import datetime
from pathlib import Path

import httpx
from dotenv import load_dotenv
from mcp.server.fastmcp import FastMCP
from mcp.server.fastmcp.exceptions import ToolError
from mcp.types import TextContent

WORKSPACE = Path(__file__).resolve().parents[1] / "agent_workspace"
DEFAULT_MODEL = "gemini-3.6-flash"
MAX_TOOL_CALLS = 64
TOOLS = {"db_schema", "db_query", "search_pois", "get_poi", "get_events", "search_knowledge", "estimate_travel"}


def instructions() -> str:
    from .server import TZ

    files = ["AGENTS.md", "SOUL.md"]
    for skill in ("danang-db", "travel-qa", "itinerary-planning"):
        directory = WORKSPACE / "skills" / skill
        files.append(f"skills/{skill}/SKILL.md")
        files.extend(path.relative_to(WORKSPACE) for path in sorted(directory.glob("references/*.md")))
    date = datetime.now(TZ).isoformat(timespec="minutes")
    documents = [f"# {file}\n{(WORKSPACE / file).read_text(encoding='utf-8')}" for file in files]
    return "\n\n".join([f"Ngày giờ hiện tại tại Đà Nẵng: {date}.", *documents])


def run_tool(mcp: FastMCP, name: str, arguments: dict):
    return asyncio.run(mcp.call_tool(name, arguments))


async def tool_response(mcp: FastMCP, names: set[str], call: dict) -> dict:
    name = call["name"]
    if name not in names:
        result = {"error": "Công cụ không khả dụng"}
    else:
        try:
            output = await asyncio.to_thread(run_tool, mcp, name, call.get("args", {}))
            if isinstance(output, tuple):
                _, result = output
            elif isinstance(output, dict):
                result = output
            elif len(output) == 1 and isinstance(output[0], TextContent):
                result = json.loads(output[0].text)
            else:
                result = {"error": "Định dạng kết quả công cụ không được hỗ trợ."}
        except (ToolError, TypeError, ValueError, KeyError, OverflowError):
            result = {"error": "Không chạy được công cụ. Kiểm tra lại tham số."}
    response = {"name": name, "response": result}
    if "id" in call:
        response["id"] = call["id"]
    return {"functionResponse": response}


async def ask(client: httpx.AsyncClient, model: str, mcp: FastMCP, history: list[dict], message: str) -> str:
    declarations = [
        {"name": tool.name, "description": tool.description, "parametersJsonSchema": tool.inputSchema}
        for tool in await mcp.list_tools() if tool.name in TOOLS
    ]
    names = {tool["name"] for tool in declarations}
    contents = [*history, {"role": "user", "parts": [{"text": message}]}]
    payload = {
        "systemInstruction": {"parts": [{"text": instructions()}]},
        "contents": contents,
        "tools": [{"functionDeclarations": declarations}],
    }
    remaining = MAX_TOOL_CALLS

    while True:
        response = await client.post(f"models/{model}:generateContent", json=payload)
        response.raise_for_status()
        data = response.json()
        candidates = data.get("candidates", [])
        if not candidates:
            reason = data.get("promptFeedback", {}).get("blockReason", "không rõ lý do")
            raise RuntimeError(f"Gemini không trả kết quả ({reason}).")

        candidate = candidates[0]
        content = candidate.get("content", {})
        parts = content.get("parts", [])
        calls = [part["functionCall"] for part in parts if "functionCall" in part]
        if not calls:
            answer = "".join(part.get("text", "") for part in parts if not part.get("thought")).strip()
            if candidate.get("finishReason") not in (None, "STOP") or not answer:
                raise RuntimeError(f"Gemini chưa hoàn tất câu trả lời ({candidate.get('finishReason', 'trống')}).")
            history[:] = [*contents, content]
            return answer

        if len(calls) > remaining:
            raise RuntimeError("Đã hết lượt tra cứu cho câu hỏi. Hãy thử thu hẹp yêu cầu.")
        remaining -= len(calls)
        results = [await tool_response(mcp, names, call) for call in calls]
        # Gửi lại nguyên nội dung model để giữ thoughtSignature (Gemini 3+).
        contents.extend([content, {"role": "user", "parts": results}])


def gemini_client(key: str) -> httpx.AsyncClient:
    return httpx.AsyncClient(
        base_url="https://generativelanguage.googleapis.com/v1beta/",
        headers={"x-goog-api-key": key},
        timeout=90,
    )


async def run(key: str, model: str, message: str | None, check: bool) -> None:
    from .server import mcp

    if check:
        names = {tool.name for tool in await mcp.list_tools()}
        if not TOOLS <= names:
            raise RuntimeError("Thiếu công cụ tra cứu DanangTrip.")
        instructions()
        print(f"Đã đọc cấu hình Gemini ({model}) và {len(TOOLS)} công cụ. Thử gọi API bằng make agent-ask.")
        return

    history: list[dict] = []
    async with gemini_client(key) as client:
        if message:
            print(await ask(client, model, mcp, history, message))
            return

        while True:
            try:
                message = (await asyncio.to_thread(input, "Bạn: ")).strip()
            except EOFError:
                return
            if message:
                try:
                    print(await ask(client, model, mcp, history, message))
                except (httpx.HTTPError, RuntimeError) as error:
                    print(f"Lỗi: {error}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--message", help="Gửi một câu hỏi")
    mode.add_argument("--interactive", action="store_true", help="Hỏi đáp nhiều lượt trong phiên")
    mode.add_argument("--check", action="store_true", help="Kiểm tra cấu hình cục bộ")
    args = parser.parse_args()
    if args.message is not None and not args.message.strip():
        parser.error("Câu hỏi rỗng. Dùng make agent-chat để hỏi đáp nhiều lượt.")

    load_dotenv(WORKSPACE.parents[1] / ".env")
    key = os.getenv("GEMINI_API_KEY", "").strip()
    if not key:
        parser.error("Thiếu GEMINI_API_KEY. Hãy đặt key trong .env ở thư mục gốc.")
    model = os.getenv("GEMINI_MODEL", "").strip() or DEFAULT_MODEL
    if not re.fullmatch(r"gemini-[a-zA-Z0-9.-]+", model):
        parser.error("GEMINI_MODEL phải là mã model Gemini (ví dụ gemini-3.6-flash).")

    try:
        asyncio.run(run(key, model, args.message, args.check))
    except (httpx.HTTPError, RuntimeError) as error:
        parser.exit(1, f"Lỗi: {error}\n")
    except KeyboardInterrupt:
        parser.exit(130, "\n")


if __name__ == "__main__":
    main()
