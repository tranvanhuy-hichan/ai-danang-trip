import asyncio
import re
from typing import Annotated

import httpx
from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field, StringConstraints

from agent_mcp.gemini import DEFAULT_MODEL, ask, gemini_client
from agent_mcp.server import mcp
from app.core.config import Settings, get_settings
from app.core.errors import AppError
from app.core.ratelimit import SlidingWindowLimiter
from app.modules.auth.deps import current_user
from app.modules.auth.models import User

router = APIRouter(tags=["chat"])
limiter = SlidingWindowLimiter(limit=10, window_seconds=60)
Message = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=4000)]


class ChatTurn(BaseModel):
    question: Message
    answer: Annotated[str, StringConstraints(min_length=1, max_length=16000)]


class ChatRequest(BaseModel):
    message: Message
    history: list[ChatTurn] = Field(default_factory=list, max_length=6)


class ChatResponse(BaseModel):
    answer: str


@router.post("/chat", response_model=ChatResponse)
async def chat(
    request: ChatRequest,
    user: Annotated[User, Depends(current_user)],
    settings: Annotated[Settings, Depends(get_settings)],
) -> ChatResponse:
    model = settings.gemini_model.strip() or DEFAULT_MODEL
    key = settings.gemini_api_key.get_secret_value().strip()
    if not key or not re.fullmatch(r"gemini-[a-zA-Z0-9.-]+", model):
        raise AppError("chat_unavailable", "Gemini is not configured", 503)

    limiter.check(str(user.id))
    history = [
        {"role": role, "parts": [{"text": text}]}
        for turn in request.history
        for role, text in (("user", turn.question), ("model", turn.answer))
    ]
    try:
        async with asyncio.timeout(105), gemini_client(key) as client:
            answer = await ask(client, model, mcp, history, request.message)
    except (TimeoutError, httpx.TimeoutException) as error:
        raise AppError("chat_timeout", "Gemini took too long to respond", 504) from error
    except (httpx.HTTPError, RuntimeError, ValueError) as error:
        raise AppError("chat_unavailable", "Gemini could not complete the request", 502) from error
    return ChatResponse(answer=answer)
