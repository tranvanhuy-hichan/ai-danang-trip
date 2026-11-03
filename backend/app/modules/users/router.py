from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.core.db import get_db
from app.modules.auth.deps import current_user
from app.modules.auth.models import User
from app.modules.auth.schemas import UpdateMeIn, UserOut
from app.modules.auth.service import to_user_out

router = APIRouter(tags=["users"])


@router.get("/me", response_model=UserOut)
def get_me(user: User = Depends(current_user)):
    return to_user_out(user)


@router.patch("/me", response_model=UserOut)
def update_me(body: UpdateMeIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    if body.display_name is not None:
        user.display_name = body.display_name.strip()
    if body.language is not None:
        user.language = body.language
    db.add(user)
    db.commit()
    return to_user_out(user)
