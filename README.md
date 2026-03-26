# BigK Admin Frontend

Flutter web admin console for the BigK platform.

## What this frontend talks to

This frontend currently depends on two backend services:

- **`kccid`** for authentication and PKCE authorization
- **`../backend`** for admin platform APIs after login

It does **not** authenticate against `kcc-backend`, and it should be configured to use the standalone `kccid` service for identity flows.

## Tech Stack

- **Framework:** Flutter Web
- **Auth:** KCC ID (OAuth 2.0 authorization code flow with PKCE)
- **Admin API:** `../backend`
- **Hosting:** Firebase Hosting

## Authentication flow

The current login flow is:

1. the frontend sends credentials + PKCE challenge to `kccid`
2. `kccid` returns an authorization code
3. the frontend exchanges that code at `kccid` for tokens
4. the frontend uses the returned bearer token against `../backend`
5. the frontend loads the admin profile from `../backend`

Important endpoints used by this app:

- `POST /kcc-id/v1/authorize`
- `POST /kcc-id/v1/token`
- backend admin profile endpoint on `../backend`

## Setup

### Prerequisites

- Flutter SDK 3.x+
- Firebase CLI

### Installation

```text
git clone https://github.com/Antonymunene010/bigk-admin.git
cd bigk-admin/frontend
cp .env.example .env
flutter pub get
flutter run -d chrome
```

## Environment

The frontend reads configuration from `frontend/.env`.

Key variables:

- `BIGK_ADMIN_API_BASE_URL`
- `BIGK_ADMIN_SERVER_URL`
- `BIGK_ADMIN_KCC_ID_BASE_URL`
- `KCC_CLIENT_ID`

### Expected meaning

| Variable | Purpose |
|---|---|
| `BIGK_ADMIN_API_BASE_URL` | Base URL for the BigK admin/backend API |
| `BIGK_ADMIN_SERVER_URL` | Root server URL for non-API assets if needed |
| `BIGK_ADMIN_KCC_ID_BASE_URL` | Base URL for the standalone `kccid` service |
| `KCC_CLIENT_ID` | OAuth client audience/client id, typically `bigk_admin` |

### Recommended configuration model

- point `BIGK_ADMIN_API_BASE_URL` to the deployed `bigk-admin/backend`
- point `BIGK_ADMIN_KCC_ID_BASE_URL` to the deployed `kccid` service
- keep `KCC_CLIENT_ID` aligned with the accepted audience in `kccid`

## Build and Deploy

### Local build

```text
cd frontend
flutter build web
```

### Firebase Hosting

```text
cd frontend
firebase deploy
```

## Hosting notes

- `firebase.json` lives in `frontend/firebase.json`
- `.firebaserc` lives in `frontend/.firebaserc`
- the publish directory is `build/web` relative to `frontend/`
- if CI deploys from the repo root, use `frontend/` as the working directory or point directly to `frontend/firebase.json`

## Project Structure

```text
frontend/
├── lib/                  Flutter application source
├── assets/               Static images and assets
├── l10n/                 Localization resources
├── web/                  Web host files
├── test/                 Frontend tests
├── pubspec.yaml          Flutter package manifest
├── analysis_options.yaml Lint configuration
└── firebase.json         Firebase Hosting config
```

## Related repositories

| Repo | Description |
|---|---|
| `../backend` | BigK admin + wallet-domain backend currently used by this frontend for admin APIs |
| `../../kccid` | Standalone identity and centralized authorization service |
| `../../bigk-wallet` | Wallet client using the same identity service |
| `../../plenorhub` | Merchant/commercial service and merchant frontend |

## Notes

- This frontend now assumes standalone KCC ID authentication.
- If login fails, verify the configured `BIGK_ADMIN_KCC_ID_BASE_URL` points to the deployed `kccid` service.
- The backend token used by this app is expected to be validated by `bigk-admin/backend` through KCC ID issuer/JWKS configuration.
- Historical references to `kcc-backend` as the auth or primary admin backend should be treated as outdated for this frontend.