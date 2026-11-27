import hashlib
import hmac
import os
from datetime import datetime, timedelta, timezone

import jwt

from .config import settings

ALGO = "HS256"


def hash_password(password: str) -> str:
    salt = os.urandom(16)
    dk = hashlib.pbkdf2_hmac("sha256", password.encode(), salt, 200_000)
    return salt.hex() + "$" + dk.hex()


def verify_password(password: str, stored: str) -> bool:
    try:
        salt_hex, dk_hex = stored.split("$")
    except ValueError:
        return False
    dk = hashlib.pbkdf2_hmac("sha256", password.encode(), bytes.fromhex(salt_hex), 200_000)
    return hmac.compare_digest(dk.hex(), dk_hex)


def _token(sub: int, kind: str, ttl: timedelta) -> str:
    now = datetime.now(timezone.utc)
    return jwt.encode(
        {"sub": str(sub), "type": kind, "iat": now, "exp": now + ttl},
        settings.jwt_secret,
        algorithm=ALGO,
    )


def create_access_token(user_id: int) -> str:
    return _token(user_id, "access", timedelta(minutes=settings.access_ttl_minutes))


def create_refresh_token(user_id: int) -> str:
    return _token(user_id, "refresh", timedelta(days=settings.refresh_ttl_days))


def decode_token(token: str, expected: str) -> int:
    payload = jwt.decode(token, settings.jwt_secret, algorithms=[ALGO])
    if payload.get("type") != expected:
        raise jwt.InvalidTokenError("wrong token type")
    return int(payload["sub"])
