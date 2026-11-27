from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import current_user
from ..models import User
from ..schemas import WeeklyInsights
from ..services import insights as svc
from .meals import user_meals
from .profile import targets_for

router = APIRouter(prefix="/insights", tags=["insights"])


@router.get("/weekly", response_model=WeeklyInsights)
def weekly(user: User = Depends(current_user), db: Session = Depends(get_db)):
    since = datetime.now(timezone.utc) - timedelta(days=8)
    return svc.weekly(user_meals(db, user.id, since), targets_for(user.profile))
