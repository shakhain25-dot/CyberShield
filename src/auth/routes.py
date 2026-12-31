"""FastAPI authentication routes: register, login, me, logout, password recovery."""

from __future__ import annotations

import logging
from dataclasses import dataclass
from datetime import datetime, timedelta

from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy import select, update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from .config import get_settings
from .database import get_db
from .email_delivery import (
    build_reset_link,
    log_reset_link,
    send_password_reset_email,
    smtp_configured,
)
from .models import PasswordResetToken, RevokedToken, User, utcnow
from .schemas import (
    ForgotPasswordRequest,
    LoginRequest,
    MessageResponse,
    RegisterRequest,
    RegisterResponse,
    ResetPasswordRequest,
    TokenResponse,
    UserOut,
)
from .security import (
    TokenExpiredError,
    TokenInvalidError,
    create_access_token,
    decode_access_token,
    expiry_from_payload,
    generate_reset_token,
    hash_password,
    hash_reset_token,
    needs_rehash,
    verify_dummy_password,
    verify_password,
)

logger = logging.getLogger("cybershield.auth")

router = APIRouter(prefix="/auth", tags=["Authentication"])
bearer_scheme = HTTPBearer(auto_error=False)


@dataclass
class AuthContext:
    user: User
    jti: str
    expires_at: datetime


def normalize_email(email: str) -> str:
    return email.strip().lower()


def _unauthorized(detail: str) -> HTTPException:
    return HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail=detail,
        headers={"WWW-Authenticate": "Bearer"},
    )


def get_current_auth(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme),
    db: Session = Depends(get_db),
) -> AuthContext:
    if (
        credentials is None
        or credentials.scheme.lower() != "bearer"
        or not credentials.credentials
    ):
        raise _unauthorized("Not authenticated.")

    try:
        payload = decode_access_token(credentials.credentials)
    except TokenExpiredError:
        raise _unauthorized("Access token has expired. Please sign in again.")
    except TokenInvalidError:
        raise _unauthorized("Invalid access token.")

    jti = payload["jti"]
    user_id = payload["sub"]

    # Genuine server-side revocation: a logged-out token can never be reused.
    if db.get(RevokedToken, jti) is not None:
        raise _unauthorized("Access token has been revoked.")

    user = db.get(User, user_id)
    if user is None:
        raise _unauthorized("Invalid access token.")

    # Password resets increment token_version, invalidating all older tokens.
    if int(payload.get("ver", 0)) != int(user.token_version):
        raise _unauthorized("Access token is no longer valid.")

    return AuthContext(user=user, jti=jti, expires_at=expiry_from_payload(payload))


def get_current_user(auth: AuthContext = Depends(get_current_auth)) -> User:
    return auth.user


@router.post("/register", response_model=RegisterResponse, status_code=status.HTTP_201_CREATED)
def register(payload: RegisterRequest, db: Session = Depends(get_db)) -> RegisterResponse:
    email = normalize_email(payload.email)

    existing = db.scalar(select(User).where(User.email == email))
    if existing is not None:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="An account with this email already exists.",
        )

    user = User(
        email=email,
        full_name=payload.full_name.strip(),
        password_hash=hash_password(payload.password),
        accepted_terms=payload.accepted_terms,
    )
    db.add(user)
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="An account with this email already exists.",
        )
    db.refresh(user)

    return RegisterResponse(
        message="Account created successfully. Please sign in.",
        user=UserOut.model_validate(user),
    )


@router.post("/login", response_model=TokenResponse)
def login(payload: LoginRequest, db: Session = Depends(get_db)) -> TokenResponse:
    email = normalize_email(payload.email)
    user = db.scalar(select(User).where(User.email == email))

    if user is None:
        verify_dummy_password(payload.password)
        raise _unauthorized("Invalid email or password.")

    if not verify_password(user.password_hash, payload.password):
        raise _unauthorized("Invalid email or password.")

    if needs_rehash(user.password_hash):
        user.password_hash = hash_password(payload.password)
        db.commit()
        db.refresh(user)

    token, expires_at = create_access_token(user, remember_me=payload.remember_me)
    return TokenResponse(
        access_token=token,
        token_type="bearer",
        expires_at=expires_at,
        remember_me=payload.remember_me,
        user=UserOut.model_validate(user),
    )


@router.get("/me", response_model=UserOut)
def me(user: User = Depends(get_current_user)) -> UserOut:
    return UserOut.model_validate(user)


@router.post("/logout", response_model=MessageResponse)
def logout(
    auth: AuthContext = Depends(get_current_auth),
    db: Session = Depends(get_db),
) -> MessageResponse:
    if db.get(RevokedToken, auth.jti) is None:
        db.add(
            RevokedToken(
                jti=auth.jti,
                user_id=auth.user.id,
                expires_at=auth.expires_at,
                revoked_at=utcnow(),
            )
        )
        try:
            db.commit()
        except IntegrityError:
            db.rollback()

    # Housekeeping: drop revocation records that have already expired.
    db.execute(RevokedToken.__table__.delete().where(RevokedToken.expires_at < utcnow()))
    db.commit()

    return MessageResponse(message="You have been signed out.")


def _generic_reset_message() -> str:
    if smtp_configured():
        return (
            "If an account exists for that email address, "
            "password reset instructions have been sent."
        )
    return (
        "If an account exists for that email address, a password reset request has been "
        "recorded. Email delivery is not configured on this server, so no email was sent; "
        "ask the administrator to check the server log for the reset link."
    )


@router.post("/forgot-password", response_model=MessageResponse)
def forgot_password(
    payload: ForgotPasswordRequest, db: Session = Depends(get_db)
) -> MessageResponse:
    email = normalize_email(payload.email)
    user = db.scalar(select(User).where(User.email == email))

    if user is not None:
        now = utcnow()
        settings = get_settings()

        # Invalidate all earlier unused reset tokens for this user.
        db.execute(
            update(PasswordResetToken)
            .where(
                PasswordResetToken.user_id == user.id,
                PasswordResetToken.used_at.is_(None),
            )
            .values(used_at=now)
        )

        raw_token = generate_reset_token()
        db.add(
            PasswordResetToken(
                user_id=user.id,
                token_hash=hash_reset_token(raw_token),
                expires_at=now + timedelta(minutes=settings.reset_token_expire_minutes),
                created_at=now,
            )
        )
        db.commit()

        reset_link = build_reset_link(raw_token)
        if smtp_configured():
            delivered = send_password_reset_email(user.email, reset_link)
            if not delivered:
                log_reset_link(user.email, reset_link)
        else:
            log_reset_link(user.email, reset_link)

    # Identical response whether or not the account exists (no email enumeration).
    return MessageResponse(message=_generic_reset_message())


@router.post("/reset-password", response_model=MessageResponse)
def reset_password(
    payload: ResetPasswordRequest, db: Session = Depends(get_db)
) -> MessageResponse:
    token_hash = hash_reset_token(payload.token)
    reset = db.scalar(
        select(PasswordResetToken).where(PasswordResetToken.token_hash == token_hash)
    )

    now = utcnow()
    if reset is None or reset.used_at is not None or reset.expires_at < now:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Invalid or expired password reset token.",
        )

    user = db.get(User, reset.user_id)
    if user is None:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Invalid or expired password reset token.",
        )

    user.password_hash = hash_password(payload.new_password)
    # Invalidate every access token issued before this password change.
    user.token_version = int(user.token_version) + 1

    db.execute(
        update(PasswordResetToken)
        .where(
            PasswordResetToken.user_id == user.id,
            PasswordResetToken.used_at.is_(None),
        )
        .values(used_at=now)
    )
    reset.used_at = now

    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Invalid or expired password reset token.",
        )

    return MessageResponse(
        message="Password has been reset successfully. Please sign in with your new password."
    )
