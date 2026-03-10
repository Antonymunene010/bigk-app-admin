# BigK Admin Frontend

Flutter web admin console for managing the BigK platform.

## Tech Stack

- **Framework:** Flutter Web
- **Auth:** KCC ID with PKCE
- **Backend target:** `../backend` for the extracted admin API, with `kcc-backend` still available as the temporary fallback path
- **Hosting:** Firebase Hosting

## Setup

### Prerequisites

- Flutter SDK 3.x+
- Firebase CLI

### Installation

```bash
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

If the admin backend cutover has not happened yet, keep these values pointed at the current shared production backend.

## Build and Deploy

### Local build

```bash
cd frontend
flutter build web
```

### Firebase Hosting

```bash
cd frontend
firebase deploy
```

## Hosting changes after the new repo layout

- `firebase.json` now lives in `frontend/firebase.json`
- `.firebaserc` now lives in `frontend/.firebaserc`
- the publish directory is still `build/web`, but it is now relative to `frontend/`
- if a CI provider deploys from the repo root, use `frontend/` as the working directory or point it to `frontend/firebase.json`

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
