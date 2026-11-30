import asyncio
import re
from typing import Annotated, Literal
import uuid

import httpx
from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field, StringConstraints
from sqlalchemy import text
from sqlalchemy.orm import Session

from agent_mcp.gemini import DEFAULT_MODEL, ask, gemini_client
from agent_mcp.server import mcp
from app.core.config import Settings, get_settings
from app.core.db import get_db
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
    session_id: str | None = None


class ChatResponse(BaseModel):
    answer: str
    session_id: str


class FeedbackIn(BaseModel):
    job_id: str
    rating: Literal[-1, 1]
    comment: str | None = Field(default=None, max_length=500)


@router.get("/chat/sessions")
def list_sessions(user: Annotated[User, Depends(current_user)], db: Annotated[Session, Depends(get_db)]):
    rows = db.execute(
        text("SELECT id, summary, created_at FROM chat_sessions WHERE user_id=:u ORDER BY created_at DESC LIMIT 30"),
        {"u": user.id},
    ).mappings()
    return [{**dict(r), "id": str(r["id"]), "created_at": r["created_at"].isoformat()} for r in rows]


@router.get("/chat/sessions/{sid}/messages")
def list_messages(sid: str, user: Annotated[User, Depends(current_user)], db: Annotated[Session, Depends(get_db)]):
    rows = db.execute(
        text("""
            SELECT m.id, m.role, m.content, m.at
            FROM chat_messages m
            JOIN chat_sessions s ON s.id=m.session_id
            WHERE m.session_id=:s AND s.user_id=:u
            ORDER BY m.at
        """),
        {"s": uuid.UUID(sid), "u": user.id},
    ).mappings()
    return [{**dict(r), "id": str(r["id"]), "at": r["at"].isoformat()} for r in rows]


@router.post("/agent-feedback", status_code=201)
def submit_feedback(body: FeedbackIn, user: Annotated[User, Depends(current_user)], db: Annotated[Session, Depends(get_db)]):
    db.execute(
        text("INSERT INTO agent_feedback(job_id, user_id, rating, comment) VALUES (:j, :u, :r, :c)"),
        {"j": uuid.UUID(body.job_id), "u": user.id, "r": body.rating, "c": body.comment},
    )
    db.commit()
    return {"status": "ok"}


@router.post("/chat", response_model=ChatResponse)
async def chat(
    request: ChatRequest,
    user: Annotated[User, Depends(current_user)],
    settings: Annotated[Settings, Depends(get_settings)],
    db: Annotated[Session, Depends(get_db)],
) -> ChatResponse:
    model = settings.gemini_model.strip() or DEFAULT_MODEL
    key = settings.gemini_api_key.get_secret_value().strip()
    if not key or not re.fullmatch(r"gemini-[a-zA-Z0-9.-]+", model):
        raise AppError("chat_unavailable", "Gemini is not configured", 503)

    limiter.check(str(user.id))
    sid = uuid.UUID(request.session_id) if request.session_id else None
    if sid is None:
        sid = db.execute(
            text("INSERT INTO chat_sessions(user_id, summary) VALUES (:u, :s) RETURNING id"),
            {"u": user.id, "s": request.message[:80]},
        ).scalar()
    db.execute(text("INSERT INTO chat_messages(session_id, role, content) VALUES (:s, 'user', :c)"), {"s": sid, "c": request.message})
    db.commit()

    history = [
        {"role": role, "parts": [{"text": text_msg}]}
        for turn in request.history
        for role, text_msg in (("user", turn.question), ("model", turn.answer))
    ]
    try:
        async with asyncio.timeout(105), gemini_client(key) as client:
            answer = await ask(client, model, mcp, history, request.message)
    except (TimeoutError, httpx.TimeoutException) as error:
        raise AppError("chat_timeout", "Gemini took too long to respond", 504) from error
    except (httpx.HTTPError, RuntimeError, ValueError) as error:
        raise AppError("chat_unavailable", "Gemini could not complete the request", 502) from error

    db.execute(text("INSERT INTO chat_messages(session_id, role, content) VALUES (:s, 'assistant', :c)"), {"s": sid, "c": answer})
    db.commit()
    return ChatResponse(answer=answer, session_id=str(sid))
