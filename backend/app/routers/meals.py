from datetime import date, datetime, timedelta, timezone

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import current_user
from ..models import Meal, Scan, User
from ..schemas import DaySummary, MealIn, MealOut, Totals
from ..services import nutrition
from .profile import targets_for

router = APIRouter(prefix="/meals", tags=["meals"])


def meal_out(m: Meal) -> MealOut:
    out = MealOut.model_validate(m)
    out.has_image = bool(m.image_path)
    return out


def user_meals(db: Session, user_id: int, since: datetime) -> list[Meal]:
    return list(db.scalars(select(Meal).where(Meal.user_id == user_id, Meal.eaten_at >= since)
                           .order_by(Meal.eaten_at.desc())))


@router.post("", response_model=MealOut, status_code=201)
def validate_meal(body: MealIn, user: User = Depends(current_user), db: Session = Depends(get_db)):
    scan = db.get(Scan, body.scan_id)
    if not scan or scan.user_id != user.id:
        raise HTTPException(404, "Scan not found")
    if scan.status != "done":
        raise HTTPException(409, "Scan is not finished")
    if db.scalar(select(Meal.id).where(Meal.scan_id == scan.id)):
        raise HTTPException(409, "Meal already saved for this scan")
    t = {k: sum(getattr(i, k) for i in scan.items) for k in ("kcal", "protein", "carbs", "fat", "fiber")}
    score, _ = nutrition.quality_score([{"food_name": i.food_name} for i in scan.items], t)
    meal = Meal(user_id=user.id, scan_id=scan.id, meal_type=body.meal_type,
                eaten_at=body.eaten_at or datetime.now(timezone.utc),
                title=", ".join(i.food_name or i.detected_name for i in scan.items)[:200],
                quality_score=score, image_path=scan.image_path, **{k: round(v, 1) for k, v in t.items()})
    db.add(meal)
    db.commit()
    return meal_out(meal)


@router.get("/history", response_model=list[MealOut])
def history(days: int = 30, user: User = Depends(current_user), db: Session = Depends(get_db)):
    since = datetime.now(timezone.utc) - timedelta(days=min(max(days, 1), 365))
    return [meal_out(m) for m in user_meals(db, user.id, since)]


@router.get("/summary", response_model=DaySummary)
def summary(day: date | None = None, user: User = Depends(current_user), db: Session = Depends(get_db)):
    day = day or datetime.now(timezone.utc).date()
    since = datetime.combine(day - timedelta(days=1), datetime.min.time(), tzinfo=timezone.utc)
    meals = [m for m in user_meals(db, user.id, since) if m.eaten_at.date() == day]
    t = Totals(**{k: round(sum(getattr(m, k) for m in meals), 1) for k in ("kcal", "protein", "carbs", "fat", "fiber")})
    targets = targets_for(user.profile)
    return DaySummary(date=day.isoformat(), totals=t, targets=targets,
                      meals=[meal_out(m) for m in meals],
                      remaining_protein_g=max(0.0, round(targets["protein_g"] - t.protein, 1)))


@router.delete("/{meal_id}", status_code=204)
def delete_meal(meal_id: int, user: User = Depends(current_user), db: Session = Depends(get_db)):
    m = db.get(Meal, meal_id)
    if not m or m.user_id != user.id:
        raise HTTPException(404, "Meal not found")
    db.delete(m)
    db.commit()
