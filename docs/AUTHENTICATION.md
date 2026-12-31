# CyberShield AI — Authentication

End-to-end authentication for the FastAPI backend (`src/auth/`) and Flutter app
(`frontend/lib/services/auth_service.dart`, `frontend/lib/services/token_storage.dart`).

## Backend

### Endpoints

| Method | Endpoint | Auth | Notes |
|---|---|---|---|
| POST | `/auth/register` | — | `{full_name, email, password, accepted_terms}` → `201`; duplicate email → `409`; validation errors → `422` |
| POST | `/auth/login` | — | `{email, password, remember_me}` → `200` with `access_token`, `expires_at`, `user`; bad credentials → `401` with generic `Invalid email or password.` |
| GET | `/auth/me` | Bearer | Returns the authenticated user; `401` for missing/expired/invalid/revoked tokens |
| POST | `/auth/logout` | Bearer | Revokes the token's `jti` in the database; the token then fails `/auth/me` and further logouts |
| POST | `/auth/forgot-password` | — | `{email}` → always `200` with the same generic message (no account enumeration) |
| POST | `/auth/reset-password` | — | `{token, new_password}` → `200`; invalid/expired/reused token → `400`; weak password → `422` |

Existing ML endpoints (`/`, `/health`, `/predict/phishing`, `/predict/transaction`) are unchanged.

### Security properties

- **Passwords**: Argon2id (`argon2-cffi`, explicit `Type.ID`, 64 MiB, time cost 2). Only hashes are stored.
- **JWT**: PyJWT HS256, signed with `CYBERSHIELD_JWT_SECRET`, claims `sub`, `email`, `type=access`,
  unique `jti`, `iat`, `exp`, and `ver` (user token version). Signature, expiry, and required claims
  are verified on every protected request.
- **Revocation**: logout inserts the `jti` into `revoked_tokens`; password reset increments
  `users.token_version`, which invalidates every previously issued access token.
- **Remember Me**: token lifetime is `CYBERSHIELD_ACCESS_TOKEN_EXPIRE_MINUTES` (default 60 min)
  when unchecked, or `CYBERSHIELD_REMEMBER_ME_EXPIRE_DAYS` (default 30 days) when checked.
  The Flutter app only persists the token (secure storage) when Remember Me is checked.
- **Password reset tokens**: random 32-byte URL-safe token; only its SHA-256 hash is stored;
  single use, 30-minute default expiry; requesting a new token invalidates older unused ones.
- **Email enumeration**: forgot-password returns the same message for unknown and existing emails.
- **JWT secret**: read from `CYBERSHIELD_JWT_SECRET`. If missing/short/placeholder, the server logs a
  warning and generates an ephemeral secret (sessions do not survive a restart). Copy `.env.example`
  to `.env` and set a strong secret for real use. `.env` and `data/*.db` are git-ignored.

### Password reset delivery (no fake email claims)

- If `CYBERSHIELD_SMTP_HOST` and `CYBERSHIELD_SMTP_FROM` are configured, the reset link is sent by SMTP.
- Otherwise **no email is sent**: the reset link is written to the backend log
  (`cybershield.auth` logger, WARNING level) and the API message explicitly tells the caller that
  email delivery is not configured. Reset tokens are never returned in API responses.
- The Flutter "Forgot Password" screen shows the backend's generic message verbatim and provides an
  "I Already Have a Reset Token" view to finish the reset without SMTP.

### Database

- SQLAlchemy 2 with SQLite. Default: `data/cybershield.db` (created on startup; git-ignored).
- Override with `CYBERSHIELD_DATABASE_URL` (e.g. `sqlite:///data/cybershield.db`).
- Tables: `users`, `revoked_tokens`, `password_reset_tokens`.
- Tests use a temporary SQLite database and never touch `data/cybershield.db`.

## Flutter

### Token storage (`lib/services/token_storage.dart`)

- `TokenStorage` interface with `SecureTokenStorage` (default) and `InMemoryTokenStorage` (tests only).
- `SecureTokenStorage` uses `flutter_secure_storage` 11.x and stores only the JWT under
  `cybershield_auth_access_token_v1`. Passwords and JWTs are never written to `shared_preferences`.
- Platform guarantees differ:

| Platform | Backing mechanism | Notes |
|---|---|---|
| Android | RSA-OAEP + AES-GCM cipher backed by Android Keystore | Requires SDK 23+; project Flutter default `minSdk` is 24. |
| iOS / macOS | Keychain | Platform default accessibility. |
| Windows | AES-GCM encrypted file + key in Windows Credential Manager | Building Windows plugins requires Visual Studio C++ ATL tools; Flutter plugin symlinks require Windows Developer Mode. |
| Linux | libsecret | Requires a Secret Service provider. |
| Web | WebCrypto-encrypted IndexedDB | Only works on HTTPS or localhost. **Not equivalent to an OS keystore; still exposed to XSS.** Do not treat web storage as strong protection. |

### Session flow

- **Login**: `POST /auth/login` → parse token → verify it and fetch the user via `GET /auth/me` →
  persist token only when Remember Me is checked → `AuthService` notifies → `MyApp` switches to the
  existing `AppShell` dashboard.
- **Startup / restore**: `AuthService.restoreSession()` reads the stored token and calls `GET /auth/me`.
  - Valid → session restored, dashboard shown.
  - `401/403` (expired, revoked, invalid) → token deleted, login shown.
  - Network failure → login shown but stored token kept for a later retry.
- **Logout**: `POST /auth/logout` with Bearer token; local token is always deleted even if the request
  fails, then `MyApp` returns to the auth flow.
- **Navigation**: unauthenticated users only see `AuthFlowScreen` (Login / Register / Forgot Password /
  Reset Token). The previous "Open Workspace (Backend Auth Pending)" preview bypass was removed.
  Authenticated users see the existing five-module `AppShell` unchanged (Dashboard, Phishing Detection,
  Transaction Fraud, Scan History, Analytics).

## Running

```powershell
# Backend (from project root)
.venv\Scripts\python.exe -m pip install -r requirements-dev.txt
Copy-Item .env.example .env   # then edit CYBERSHIELD_JWT_SECRET
.venv\Scripts\python.exe -m uvicorn src.common.api:app --reload --host 127.0.0.1 --port 8000

# Frontend (from frontend/)
flutter pub get
flutter run -d windows   # or: -d chrome, -d android
```

Backend tests: `.venv\Scripts\python.exe -m pytest tests -q`
Frontend tests: `cd frontend; flutter analyze; flutter test`
