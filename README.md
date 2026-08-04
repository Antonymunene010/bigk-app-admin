# BigK Admin Panel (`bigk-app-admin`)

Flutter web admin console for the BigK platform.

## Architecture

This frontend depends on two backend services:

- **`kccid-backend`** (`https://auth.bigkpay.com`) for identity, OTP, and OAuth 2.0 PKCE authentication.
- **`bigk-app-backend`** (`https://api.bigkpay.com`) for administrative endpoints.

## Tech Stack

- **Framework:** Flutter Web (Dart 3.x)
- **Auth:** KCC ID (OAuth 2.0 PKCE flow)
- **Hosting:** Firebase Hosting / Static Nginx

## Setup & Local Run

```bash
git clone https://github.com/Antonymunene010/bigk-app-admin.git
cd bigk-app-admin
cp .env.example .env
flutter pub get
flutter run -d chrome
```

## Environment Configuration

Environment variables are loaded from `.env` in the root:

| Variable | Purpose | Default |
|---|---|---|
| `BIGK_ADMIN_API_BASE_URL` | Base URL for BigK Admin backend API | `https://api.bigkpay.com` |
| `BIGK_ADMIN_KCC_ID_BASE_URL` | Base URL for KCC ID Auth service | `https://auth.bigkpay.com` |
| `KCC_CLIENT_ID` | OAuth Client ID audience | `bigk_admin` |

## Build and Deploy

```bash
# Build release assets
flutter build web --release

# Deploy to Firebase Hosting
firebase deploy --only hosting
```

## Project Structure

```text
bigk-app-admin/
├── lib/                  Flutter application source code
├── assets/               Static images and icons
├── web/                  HTML index host and service worker
├── test/                 Unit and widget tests
├── pubspec.yaml          Flutter manifest and dependencies
└── firebase.json         Firebase Hosting configuration
```

## Platform Repositories

| Repo Name | Component Description |
|---|---|
| `bigk-app-backend` | Laravel admin API backend |
| `bigk-app-frontend` | BigK Wallet Flutter application |
| `kccid-admin` | Central KCC ID administration console |
| `kccid-backend` | Centralized identity and OIDC backend |
| `plenorhub-portal` | Merchant portal, admin portal, and landing page |
| `plenorhub-backend` | Shared e-commerce API backend |