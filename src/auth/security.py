"""Password hashing (Argon2id), JWT issuance/verification, and reset-token helpers."""

from __future__ import annotations

import hashlib
import secrets
import uuid
from datetime import datetime, timedelta, timezone

import jwt
from argon2 import PasswordHasher
from argon2.exceptions import InvalidHashError, VerificationError, VerifyMismatchError
from argon2.low_level import Type
from jwt.exceptions import ExpiredSignatureError, InvalidTokenError

from .config import get_settings
from .models import User


class TokenError(Exception):
    """Base class for access-token validation failures."""


class TokenExpiredError(TokenError):
    pass


class TokenInvalidError(TokenError):
    pass


# Explicit Argon2id parameters (OWASP-friendly defaults).
password_hasher = PasswordHasher(
    time_cost=2,
    memory_cost=65536,
    parallelism=1,
    hash_len=32,
    salt_len=16,
    type=Type.ID,
)

# Used to equalize response timing when an email does not exist.
_DUMMY_HASH = password_hasher.hash(secrets.token_urlsafe(32))

TOKEN_TYPE_ACCESS = "access"


def hash_password(password: str) -> str:
    return password_hasher.hash(password)


def verify_password(password_hash: str, password: str) -> bool:
    try:
        return password_hasher.verify(password_hash, password)
    except (VerifyMismatchError, VerificationError, InvalidHashError):
        return False


def verify_dummy_password(password: str) -> None:
    """Burn comparable CPU time for unknown-account login attempts."""
    try:
        password_hasher.verify(_DUMMY_HASH, password)
    except (VerifyMismatchError, VerificationError, InvalidHashError):
        pass


def needs_rehash(password_hash: str) -> bool:
    try:
        return password_hasher.check_needs_rehash(password_hash)
    except InvalidHashError:
        return True


def create_access_token(user: User, remember_me: bool = False) -> tuple[str, datetime]:
    """Create a signed JWT. Returns (token, aware UTC expiry)."""
    settings = get_settings()
    now = datetime.now(timezone.utc)
    if remember_me:
        lifetime = timedelta(days=settings.remember_me_expire_days)
    else:
        lifetime = timedelta(minutes=settings.access_token_expire_minutes)
    expires_at = now + lifetime
    payload = {
        "sub": user.id,
        "email": user.email,
        "type": TOKEN_TYPE_ACCESS,
        "jti": uuid.uuid4().hex,
        "iat": int(now.timestamp()),
        "exp": int(expires_at.timestamp()),
        "ver": int(user.token_version),
    }
    token = jwt.encode(payload, settings.jwt_secret, algorithm=settings.jwt_algorithm)
    return token, expires_at


def decode_access_token(token: str) -> dict:
    """Verify signature, expiration, and required claims. Returns the payload."""
    settings = get_settings()
    try:
        payload = jwt.decode(
            token,
            settings.jwt_secret,
            algorithms=[settings.jwt_algorithm],
            options={"require": ["sub", "jti", "exp", "iat", "type"]},
        )
    except ExpiredSignatureError as exc:
        raise TokenExpiredError("Access token has expired.") from exc
    except InvalidTokenError as exc:
        raise TokenInvalidError("Invalid access token.") from exc

    if payload.get("type") != TOKEN_TYPE_ACCESS:
        raise TokenInvalidError("Invalid access token.")
    if not isinstance(payload.get("sub"), str) or not isinstance(payload.get("jti"), str):
        raise TokenInvalidError("Invalid access token.")
    return payload


def expiry_from_payload(payload: dict) -> datetime:
    """Convert the JWT `exp` claim to a naive UTC datetime for DB storage."""
    return datetime.fromtimestamp(int(payload["exp"]), tz=timezone.utc).replace(tzinfo=None)


def generate_reset_token() -> str:
    return secrets.token_urlsafe(32)


def hash_reset_token(token: str) -> str:
    return hashlib.sha256(token.encode("utf-8")).hexdigest()
