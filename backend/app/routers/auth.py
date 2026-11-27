import jwt
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import Profile, User
from ..schemas import LoginIn, RefreshIn, RegisterIn, TokenOut
from ..security import (create_access_token, create_refresh_token, decode_token, hash_password,
                        verify_password)

router = APIRouter(prefix="/auth", tags=["auth"])


def _tokens(uid: int) -> TokenOut:
    return TokenOut(access_token=create_access_token(uid), refresh_token=create_refresh_token(uid))


@router.post("/register", response_model=TokenOut, status_code=201)
def register(body: RegisterIn, db: Session = Depends(get_db)):
    email = body.email.lower()
    if db.scalar(select(User).where(User.email == email)):
        raise HTTPException(status.HTTP_409_CONFLICT, "Email already registered")
    user = User(email=email, password_hash=hash_password(body.password))
    user.profile = Profile(name=body.name)
    db.add(user)
    db.commit()
    return _tokens(user.id)


@router.post("/login", response_model=TokenOut)
def login(body: LoginIn, db: Session = Depends(get_db)):
    user = db.scalar(select(User).where(User.email == body.email.lower()))
    if not user or not verify_password(body.password, user.password_hash):
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Invalid credentials")
    return _tokens(user.id)


@router.post("/refresh", response_model=TokenOut)
def refresh(body: RefreshIn, db: Session = Depends(get_db)):
    try:
        uid = decode_token(body.refresh_token, "refresh")
    except jwt.PyJWTError:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Invalid refresh token")
    if not db.get(User, uid):
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "User not found")
    return _tokens(uid)
