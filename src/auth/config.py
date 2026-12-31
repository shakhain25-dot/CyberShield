"""Authentication configuration loaded from environment variables."""

from __future__ import annotations

import logging
import os
import secrets
from dataclasses import dataclass
from functools import lru_cache
from pathlib import Path

from dotenv import load_dotenv

logger = logging.getLogger("cybershield.auth")

ROOT_DIR = Path(__file__).resolve().parents[2]
load_dotenv(ROOT_DIR / ".env")

_INSECURE_SECRET_MARKERS = ("replace", "change-me", "changeme", "example", "secret-key")


def _env(name: str, default: str = "") -> str:
    return (os.getenv(name) or default).strip()


def _env_int(name: str, default: int) -> int:
    raw = _env(name)
    if not raw:
        return default
    try:
        return int(raw)
    except ValueError:
        logger.warning("Invalid integer for %s; using default %s", name, default)
        return default


def _resolve_database_url(url: str) -> str:
    """Resolve relative SQLite paths against the project root and create the folder."""
    prefix = "sqlite:///"
    if url.startswith(prefix) and not url.startswith("sqlite:////"):
        raw_path = url[len(prefix):]
        if raw_path and raw_path != ":memory:":
            path = Path(raw_path)
            if not path.is_absolute():
                path = ROOT_DIR / path
            path.parent.mkdir(parents=True, exist_ok=True)
            return f"{prefix}{path.as_posix()}"
    return url


@dataclass(frozen=True)
class Settings:
    database_url: str
    jwt_secret: str
    jwt_algorithm: str
    access_token_expire_minutes: int
    remember_me_expire_days: int
    reset_token_expire_minutes: int
    reset_url_base: str
    smtp_host: str
    smtp_port: int
    smtp_username: str
    smtp_password: str
    smtp_from: str
    smtp_use_tls: bool


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    default_db = f"sqlite:///{(ROOT_DIR / 'data' / 'cybershield.db').as_posix()}"
    database_url = _resolve_database_url(_env("CYBERSHIELD_DATABASE_URL", default_db))

    secret = _env("CYBERSHIELD_JWT_SECRET")
    lowered = secret.lower()
    if not secret or len(secret) < 32 or any(m in lowered for m in _INSECURE_SECRET_MARKERS):
        logger.warning(
            "CYBERSHIELD_JWT_SECRET is missing, too short, or a placeholder. "
            "Generating an ephemeral signing secret for this process only. "
            "Set a strong secret in .env for persistent sessions."
        )
        secret = secrets.token_urlsafe(48)

    return Settings(
        database_url=database_url,
        jwt_secret=secret,
        jwt_algorithm=_env("CYBERSHIELD_JWT_ALGORITHM", "HS256"),
        access_token_expire_minutes=max(1, _env_int("CYBERSHIELD_ACCESS_TOKEN_EXPIRE_MINUTES", 60)),
        remember_me_expire_days=max(1, _env_int("CYBERSHIELD_REMEMBER_ME_EXPIRE_DAYS", 30)),
        reset_token_expire_minutes=max(1, _env_int("CYBERSHIELD_RESET_TOKEN_EXPIRE_MINUTES", 30)),
        reset_url_base=_env(
            "CYBERSHIELD_RESET_URL_BASE", "http://localhost:8000/reset-password"
        ),
        smtp_host=_env("CYBERSHIELD_SMTP_HOST"),
        smtp_port=_env_int("CYBERSHIELD_SMTP_PORT", 587),
        smtp_username=_env("CYBERSHIELD_SMTP_USERNAME"),
        smtp_password=_env("CYBERSHIELD_SMTP_PASSWORD"),
        smtp_from=_env("CYBERSHIELD_SMTP_FROM"),
        smtp_use_tls=_env("CYBERSHIELD_SMTP_USE_TLS", "true").lower() not in {"0", "false", "no"},
    )
