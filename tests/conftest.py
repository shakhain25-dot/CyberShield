"""Shared pytest fixtures: isolated SQLite database and a started FastAPI app."""

from __future__ import annotations

import os
import tempfile
from pathlib import Path

# Configure an isolated test database and deterministic JWT secret BEFORE the app imports.
_TMP_DIR = Path(tempfile.mkdtemp(prefix="cybershield-tests-"))
_DB_FILE = (_TMP_DIR / "test_auth.db").as_posix()
os.environ["CYBERSHIELD_DATABASE_URL"] = f"sqlite:///{_DB_FILE}"
os.environ["CYBERSHIELD_JWT_SECRET"] = "test-secret-" + "x" * 40
os.environ["CYBERSHIELD_SMTP_HOST"] = ""
os.environ["CYBERSHIELD_SMTP_FROM"] = ""
os.environ["CYBERSHIELD_SMTP_USERNAME"] = ""
os.environ["CYBERSHIELD_SMTP_PASSWORD"] = ""
os.environ["CYBERSHIELD_RESET_URL_BASE"] = "http://localhost:8000/reset-password"

import pytest  # noqa: E402
from fastapi.testclient import TestClient  # noqa: E402

from src.auth.database import Base, engine  # noqa: E402
from src.common.api import app  # noqa: E402


@pytest.fixture(scope="session")
def client():
    # Context manager triggers the app startup event (init_db + ML model loading).
    with TestClient(app) as test_client:
        yield test_client


@pytest.fixture(autouse=True)
def isolated_db():
    Base.metadata.drop_all(bind=engine)
    Base.metadata.create_all(bind=engine)
    yield
