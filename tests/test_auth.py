"""Backend tests for the CyberShield AI authentication system."""

from __future__ import annotations

import hashlib
import logging
import re
from datetime import datetime, timedelta, timezone
from types import SimpleNamespace
from urllib.parse import parse_qs, urlparse

import jwt
import pytest
from sqlalchemy import select

from src.auth.config import get_settings
from src.auth.database import SessionLocal
from src.auth.models import PasswordResetToken, RevokedToken, User, utcnow
from src.auth.security import (
    TokenExpiredError,
    TokenInvalidError,
    create_access_token,
    decode_access_token,
)

STRONG_PASSWORD = "StrongPass1"
NEW_PASSWORD = "NewerPass2"


def register_payload(**overrides):
    payload = {
        "full_name": "Test User",
        "email": "test.user@example.com",
        "password": STRONG_PASSWORD,
        "accepted_terms": True,
    }
    payload.update(overrides)
    return payload


def register(client, **overrides):
    return client.post("/auth/register", json=register_payload(**overrides))


def login(client, email="test.user@example.com", password=STRONG_PASSWORD, remember_me=False):
    return client.post(
        "/auth/login",
        json={"email": email, "password": password, "remember_me": remember_me},
    )


def auth_header(token: str) -> dict:
    return {"Authorization": f"Bearer {token}"}


def register_and_login(client, **login_overrides) -> str:
    assert register(client).status_code == 201
    response = login(client, **login_overrides)
    assert response.status_code == 200
    return response.json()["access_token"]


def extract_reset_token_from_logs(caplog_text: str) -> str:
    match = re.search(r"token=([A-Za-z0-9_\-%]+)", caplog_text)
    assert match, f"No reset token found in logs: {caplog_text!r}"
    return parse_qs(urlparse(f"http://x/?token={match.group(1)}").query)["token"][0]


# ---------------------------------------------------------------------------
# Registration
# ---------------------------------------------------------------------------


def test_registration_success(client):
    response = register(
        client,
        full_name="  Ada Lovelace  ",
        email="Ada.Lovelace@Example.COM",
    )
    assert response.status_code == 201, response.text
    body = response.json()
    assert body["message"]
    assert body["user"]["email"] == "ada.lovelace@example.com"
    assert body["user"]["full_name"] == "Ada Lovelace"
    assert body["user"]["accepted_terms"] is True
    assert "password" not in body["user"]
    assert "password_hash" not in body["user"]
    assert STRONG_PASSWORD not in response.text

    with SessionLocal() as db:
        user = db.scalar(select(User).where(User.email == "ada.lovelace@example.com"))
        assert user is not None
        assert user.password_hash.startswith("$argon2id$")
        assert user.password_hash != STRONG_PASSWORD
        assert STRONG_PASSWORD not in user.password_hash


def test_duplicate_email_rejected_case_insensitively(client):
    assert register(client, email="dupe@example.com").status_code == 201
    response = register(client, email="DUPE@Example.com")
    assert response.status_code == 409
    assert "already exists" in response.json()["detail"].lower()

    with SessionLocal() as db:
        users = db.scalars(select(User).where(User.email == "dupe@example.com")).all()
        assert len(users) == 1


@pytest.mark.parametrize("email", ["not-an-email", "missing@domain", "@example.com", "a b@example.com", ""])
def test_invalid_email_rejected(client, email):
    response = register(client, email=email)
    assert response.status_code == 422


@pytest.mark.parametrize(
    "password",
    [
        "short1A",          # too short
        "alllowercase1",    # no uppercase
        "ALLUPPERCASE1",    # no lowercase
        "NoDigitsHere",     # no digit
        "A1" + "a" * 200,   # too long (>128)
        "",
    ],
)
def test_weak_password_rejected(client, password):
    response = register(client, password=password)
    assert response.status_code == 422


def test_terms_acceptance_validation(client):
    response = register(client, accepted_terms=False)
    assert response.status_code == 422
    assert "Terms and Conditions" in response.text

    payload = register_payload()
    payload.pop("accepted_terms")
    response = client.post("/auth/register", json=payload)
    assert response.status_code == 422

    with SessionLocal() as db:
        assert db.scalars(select(User)).all() == []


# ---------------------------------------------------------------------------
# Login / JWT / current user
# ---------------------------------------------------------------------------


def test_login_success_and_remember_me_lifetime(client):
    assert register(client).status_code == 201

    normal = login(client, remember_me=False)
    assert normal.status_code == 200, normal.text
    body = normal.json()
    assert body["token_type"] == "bearer"
    assert body["remember_me"] is False
    assert body["user"]["email"] == "test.user@example.com"
    assert "password_hash" not in body["user"]
    assert STRONG_PASSWORD not in normal.text

    payload = decode_access_token(body["access_token"])
    assert payload["sub"] == body["user"]["id"]
    assert payload["type"] == "access"
    assert payload["jti"]
    normal_lifetime = payload["exp"] - payload["iat"]
    assert normal_lifetime == get_settings().access_token_expire_minutes * 60

    remembered = login(client, remember_me=True)
    assert remembered.status_code == 200
    remembered_payload = decode_access_token(remembered.json()["access_token"])
    assert remembered_payload["jti"] != payload["jti"]
    remembered_lifetime = remembered_payload["exp"] - remembered_payload["iat"]
    assert remembered_lifetime == get_settings().remember_me_expire_days * 24 * 60 * 60
    assert remembered_lifetime > normal_lifetime


def test_invalid_password_rejected_with_generic_message(client):
    assert register(client).status_code == 201

    wrong_password = login(client, password="WrongPass9")
    unknown_email = login(client, email="nobody@example.com", password="WrongPass9")
    assert wrong_password.status_code == 401
    assert unknown_email.status_code == 401
    assert wrong_password.json()["detail"] == "Invalid email or password."
    assert unknown_email.json()["detail"] == wrong_password.json()["detail"]


def test_jwt_validation_rejects_tampered_expired_and_wrong_type_tokens():
    settings = get_settings()
    user = SimpleNamespace(id="user-1", email="user@example.com", token_version=0)

    token, _ = create_access_token(user)
    payload = decode_access_token(token)
    assert payload["sub"] == "user-1"
    assert payload["ver"] == 0

    # Tampered signature
    tampered = token[:-2] + ("AA" if not token.endswith("AA") else "BB")
    with pytest.raises(TokenInvalidError):
        decode_access_token(tampered)

    # Expired token (valid signature, exp in the past)
    expired_payload = dict(payload)
    now_utc = datetime.now(timezone.utc)
    expired_payload["iat"] = int((now_utc - timedelta(hours=2)).timestamp())
    expired_payload["exp"] = int((now_utc - timedelta(hours=1)).timestamp())
    expired_token = jwt.encode(expired_payload, settings.jwt_secret, algorithm=settings.jwt_algorithm)
    with pytest.raises(TokenExpiredError):
        decode_access_token(expired_token)

    # Wrong token type
    wrong_type = dict(payload)
    wrong_type["type"] = "refresh"
    wrong_type_token = jwt.encode(wrong_type, settings.jwt_secret, algorithm=settings.jwt_algorithm)
    with pytest.raises(TokenInvalidError):
        decode_access_token(wrong_type_token)

    # Signed with a different secret
    foreign_token = jwt.encode(payload, "some-other-secret-" + "y" * 40, algorithm=settings.jwt_algorithm)
    with pytest.raises(TokenInvalidError):
        decode_access_token(foreign_token)

    # Missing required claims
    bare_token = jwt.encode({"sub": "user-1"}, settings.jwt_secret, algorithm=settings.jwt_algorithm)
    with pytest.raises(TokenInvalidError):
        decode_access_token(bare_token)


def test_current_user_retrieval(client):
    register_response = register(client).json()
    token = login(client).json()["access_token"]

    me = client.get("/auth/me", headers=auth_header(token))
    assert me.status_code == 200
    assert me.json()["id"] == register_response["user"]["id"]
    assert me.json()["email"] == "test.user@example.com"
    assert me.json()["full_name"] == "Test User"
    assert "password_hash" not in me.json()

    assert client.get("/auth/me").status_code == 401
    assert client.get("/auth/me", headers=auth_header("garbage")).status_code == 401
    assert client.get("/auth/me", headers={"Authorization": "Basic abc"}).status_code == 401


# ---------------------------------------------------------------------------
# Logout / revocation
# ---------------------------------------------------------------------------


def test_logout_revokes_token_server_side(client):
    token = register_and_login(client)
    assert client.get("/auth/me", headers=auth_header(token)).status_code == 200

    logout = client.post("/auth/logout", headers=auth_header(token))
    assert logout.status_code == 200

    me_after = client.get("/auth/me", headers=auth_header(token))
    assert me_after.status_code == 401
    assert "revoked" in me_after.json()["detail"].lower()

    # Reusing the revoked token for logout must also fail.
    assert client.post("/auth/logout", headers=auth_header(token)).status_code == 401

    with SessionLocal() as db:
        revoked = db.scalars(select(RevokedToken)).all()
        assert len(revoked) == 1

    # A fresh login still works after logout.
    fresh = login(client).json()["access_token"]
    assert client.get("/auth/me", headers=auth_header(fresh)).status_code == 200


# ---------------------------------------------------------------------------
# Password recovery
# ---------------------------------------------------------------------------


def test_forgot_password_generic_response_without_enumeration(client, caplog):
    assert register(client).status_code == 201
    caplog.set_level(logging.WARNING, logger="cybershield.auth")

    existing = client.post("/auth/forgot-password", json={"email": "test.user@example.com"})
    missing = client.post("/auth/forgot-password", json={"email": "missing@example.com"})

    assert existing.status_code == 200
    assert missing.status_code == 200
    assert existing.json() == missing.json()
    message = existing.json()["message"]
    assert "If an account exists" in message
    # SMTP is not configured in tests: must not claim an email was delivered.
    assert "no email was sent" in message.lower()

    body_text = existing.text
    assert "token" not in body_text.lower()
    assert "http" not in body_text.lower()

    with SessionLocal() as db:
        tokens = db.scalars(select(PasswordResetToken)).all()
        assert len(tokens) == 1
        assert len(tokens[0].token_hash) == 64
        assert tokens[0].used_at is None

    # Invalid email still returns validation error (422), not a lookup failure.
    assert client.post("/auth/forgot-password", json={"email": "nope"}).status_code == 422


def _request_reset_token(client, caplog, email="test.user@example.com") -> str:
    caplog.clear()
    caplog.set_level(logging.WARNING, logger="cybershield.auth")
    response = client.post("/auth/forgot-password", json={"email": email})
    assert response.status_code == 200
    return extract_reset_token_from_logs(caplog.text)


def test_password_reset_token_validation_end_to_end(client, caplog):
    original_token = register_and_login(client)

    raw_token = _request_reset_token(client, caplog)

    # Only the hash is stored, never the raw token.
    with SessionLocal() as db:
        stored = db.scalars(select(PasswordResetToken)).all()
        assert len(stored) == 1
        assert stored[0].token_hash == hashlib.sha256(raw_token.encode()).hexdigest()
        assert stored[0].token_hash != raw_token

    # Weak new password is rejected by schema validation.
    weak = client.post(
        "/auth/reset-password", json={"token": raw_token, "new_password": "weak"}
    )
    assert weak.status_code == 422

    # Invalid token is rejected.
    bogus = client.post(
        "/auth/reset-password",
        json={"token": "x" * 40, "new_password": NEW_PASSWORD},
    )
    assert bogus.status_code == 400
    assert "Invalid or expired" in bogus.json()["detail"]

    # Valid reset succeeds.
    reset = client.post(
        "/auth/reset-password", json={"token": raw_token, "new_password": NEW_PASSWORD}
    )
    assert reset.status_code == 200, reset.text
    assert "reset successfully" in reset.json()["message"].lower()

    # Old password no longer works; new password does.
    assert login(client, password=STRONG_PASSWORD).status_code == 401
    assert login(client, password=NEW_PASSWORD).status_code == 200

    # Token cannot be reused.
    reuse = client.post(
        "/auth/reset-password", json={"token": raw_token, "new_password": "AnotherPass3"}
    )
    assert reuse.status_code == 400

    # Access tokens issued before the reset are invalidated.
    assert client.get("/auth/me", headers=auth_header(original_token)).status_code == 401


def test_expired_and_superseded_reset_tokens_rejected(client, caplog):
    assert register(client).status_code == 201
    first_token = _request_reset_token(client, caplog)
    second_token = _request_reset_token(client, caplog)
    assert first_token != second_token

    # Requesting a newer reset token invalidates older unused ones.
    superseded = client.post(
        "/auth/reset-password", json={"token": first_token, "new_password": NEW_PASSWORD}
    )
    assert superseded.status_code == 400

    second_valid = client.post(
        "/auth/reset-password", json={"token": second_token, "new_password": NEW_PASSWORD}
    )
    assert second_valid.status_code == 200

    # Force an expired token directly into the database and verify rejection.
    third_token = _request_reset_token(client, caplog)
    with SessionLocal() as db:
        record = db.scalar(
            select(PasswordResetToken).where(
                PasswordResetToken.token_hash
                == hashlib.sha256(third_token.encode()).hexdigest()
            )
        )
        assert record is not None
        record.expires_at = utcnow() - timedelta(minutes=1)
        db.commit()

    expired = client.post(
        "/auth/reset-password", json={"token": third_token, "new_password": "AnotherPass3"}
    )
    assert expired.status_code == 400
    assert "Invalid or expired" in expired.json()["detail"]
