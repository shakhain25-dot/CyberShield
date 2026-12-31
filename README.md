# CyberShield AI

An AI-powered cybersecurity project for detecting **banking phishing URLs** and **fraudulent financial transactions**, with a FastAPI backend, a Flutter client, and end-to-end account authentication.

## Features

- **Phishing detection** — character-level CNN plus classical ML baselines for URL risk analysis (`POST /predict/phishing`).
- **Transaction fraud detection** — Decision Tree, Random Forest, and XGBoost models (`POST /predict/transaction`).
- **Authentication** — register, login, session restore, logout, forgot/reset password. Argon2id password hashing, signed JWTs with expiry and server-side revocation, Remember Me (60 minutes vs 30 days), and secure token storage in the Flutter app.
- **Flutter app** — Login / Register / Forgot Password / Reset Password, then a protected workspace with Dashboard, Phishing Detection, Transaction Fraud, Scan History, and Analytics. Unauthenticated users cannot reach the workspace.
- **Tests** — 26 backend tests (pytest, isolated temporary SQLite, mocked email/log flow) and 31 Flutter tests (mocked HTTP client, widget and session flows).

## Project Structure

```text
CyberShield_AI/
├── src/
│   ├── auth/              # Authentication package (routes, models, security, config)
│   └── common/            # FastAPI app, ML services, helpers
├── frontend/              # Flutter application (Android, Web, Windows, iOS, macOS, Linux)
│   ├── lib/
│   │   ├── screens/       # Auth flow and the five workspace modules
│   │   ├── services/      # AuthService, TokenStorage, ApiService, scan history
│   │   ├── models/        # Auth request/response models
│   │   └── widgets/       # Auth form widgets and shared UI
│   └── test/              # Auth service and widget tests
├── models/                # Trained phishing and transaction models (Git LFS for large artifacts)
├── data/                  # Local SQLite DB at runtime (git-ignored)
├── tests/                 # Backend pytest suite
├── docs/AUTHENTICATION.md # Authentication architecture and security notes
├── requirements.txt       # Runtime dependencies
├── requirements-dev.txt   # Runtime + test dependencies
└── .env.example           # Environment variable template
```

`datasets/` and `.env` are intentionally **not** tracked. The legacy `backend/` folder from the initial scaffold is kept for history; the active backend lives in `src/` (`src.common.api:app`).

## Quick Start

> The large KNN phishing model (`models/phishing/knn_model.joblib`) is stored with Git LFS. Install Git LFS (`git lfs install`) before cloning so the model downloads automatically. It is only used by the training script, not by the running API.

### 1. Backend

From the project root (Windows PowerShell):

```powershell
py -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements-dev.txt
Copy-Item .env.example .env   # then edit CYBERSHIELD_JWT_SECRET
python -m uvicorn src.common.api:app --reload --host 127.0.0.1 --port 8000
```

- API root: `http://127.0.0.1:8000/`
- Health: `http://127.0.0.1:8000/health`
- Swagger docs: `http://127.0.0.1:8000/docs`

The SQLite database is created at `data/cybershield.db` on startup. Set a strong `CYBERSHIELD_JWT_SECRET` in `.env`; if it is missing, the server generates an ephemeral secret and logs a warning. Email delivery is optional — without `CYBERSHIELD_SMTP_HOST` / `CYBERSHIELD_SMTP_FROM`, password reset links are written to the server log only, and the API says so explicitly.

### 2. Flutter app

```powershell
cd frontend
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000
# or, on a machine with the Windows 10 SDK / Visual Studio C++ tools:
flutter run -d windows --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

For a static release web build served locally:

```powershell
flutter build web --release --dart-define=API_BASE_URL=http://127.0.0.1:8000
python -m http.server 5010 --bind 127.0.0.1 --directory build/web
```

### 3. Tests

```powershell
# Backend (project root)
.\.venv\Scripts\python.exe -m pytest tests -q

# Frontend
cd frontend
flutter analyze
flutter test
```

## API Endpoints

| Method | Endpoint | Description |
|---|---|---|
| GET | `/` | Backend running message |
| GET | `/health` | Health check and model load status |
| POST | `/predict/phishing` | Phishing URL prediction (CNN + model ensemble) |
| POST | `/predict/transaction` | Transaction fraud prediction (Decision Tree, Random Forest, XGBoost) |
| POST | `/auth/register` | Create account (`full_name`, `email`, `password`, `accepted_terms`) |
| POST | `/auth/login` | Sign in (`email`, `password`, `remember_me`) and receive a JWT |
| GET | `/auth/me` | Return the authenticated user for a Bearer token |
| POST | `/auth/logout` | Revoke the current token server-side |
| POST | `/auth/forgot-password` | Request a password reset (generic response, no account enumeration) |
| POST | `/auth/reset-password` | Complete a password reset with a single-use token |

See [docs/AUTHENTICATION.md](docs/AUTHENTICATION.md) for authentication details, token storage guarantees per platform, and security notes.

## Technology Stack

| Area | Technology |
|---|---|
| Backend API | Python 3.12, FastAPI, Uvicorn |
| Auth & database | SQLAlchemy 2, SQLite, PyJWT, argon2-cffi |
| Machine learning | PyTorch (phishing CNN), scikit-learn, XGBoost, Joblib, Pandas, NumPy |
| Frontend | Flutter, Dart, `http`, `flutter_secure_storage`, `shared_preferences` (non-sensitive settings only) |
| Tests | pytest, httpx, Flutter test, `http/testing` `MockClient` |

## Security Notes

- Passwords are hashed with Argon2id and never stored or logged in plaintext.
- JWTs are HS256-signed, include a unique `jti`, and are revoked on logout; password reset invalidates older tokens.
- The Flutter app stores the JWT with `flutter_secure_storage`. On web it is protected by WebCrypto in IndexedDB, which is weaker than a native keystore (XSS-exposed) and only works on HTTPS or localhost.
- `.env`, SQLite databases, datasets, and build artifacts are git-ignored.

## Status

Backend authentication, ML prediction endpoints, the Flutter app, and automated test suites are implemented and passing. Remaining limitations (SMTP delivery untested, no refresh tokens/rate limiting/email verification, web storage caveats) are documented in `docs/AUTHENTICATION.md`.
