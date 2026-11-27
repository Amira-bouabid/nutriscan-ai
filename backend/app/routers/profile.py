from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import current_user
from ..models import Profile, User
from ..schemas import ProfileIO, ProfileOut
from ..services.targets import compute_targets

router = APIRouter(prefix="/profile", tags=["profile"])


def targets_for(p: Profile) -> dict:
    return compute_targets(p.sex, p.age, p.height_cm, p.weight_kg, p.activity, p.goal)


def to_out(p: Profile) -> ProfileOut:
    return ProfileOut(name=p.name, sex=p.sex, age=p.age, height_cm=p.height_cm, weight_kg=p.weight_kg,
                      activity=p.activity, goal=p.goal, diet=p.diet, allergies=p.allergies or [],
                      targets=targets_for(p))


@router.get("", response_model=ProfileOut)
def get_profile(user: User = Depends(current_user)):
    return to_out(user.profile)


@router.put("", response_model=ProfileOut)
def put_profile(body: ProfileIO, user: User = Depends(current_user), db: Session = Depends(get_db)):
    p = db.get(Profile, user.id)
    for k, v in body.model_dump().items():
        setattr(p, k, v)
    db.commit()
    return to_out(p)
