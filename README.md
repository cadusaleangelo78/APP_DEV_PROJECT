# TrackFlow

TrackFlow is a Flutter personal budget tracker backed by an Express API and SQLite. The app includes onboarding, account registration and login, password recovery, a financial overview, transaction history, period-based analytics, user-scoped notifications, manually tracked bank cards, and account settings.

## Requirements

- Flutter 3.27 or newer and Dart 3.6 or newer
- Node.js 22 or newer and npm
- Android Studio for Android, Xcode for iOS, or Visual Studio with the Desktop development with C++ workload for Windows

## Native runner projects

Android, iOS, and Windows runner folders are included. After cloning, resolve the Flutter packages from the repository root:

```powershell
flutter pub get
```

If you deliberately regenerate the native projects for a new Flutter setup, run `flutter create --platforms=android,ios,windows --project-name=trackflow .` and keep the existing `lib/` source.

## Start the API

In a terminal at the repository root:

```powershell
npm.cmd install
npm.cmd run dev:server
```

The API listens on port `3000` and creates `server/data/trackflow.db` automatically.

## Run the Flutter app

For development, start the API and run the app with your phone and laptop on the same Wi-Fi network. No USB cable is needed. The current default address is `http://192.168.1.39:3000/api`; if the laptop's address changes, use its current IPv4 address instead.

```powershell
npm.cmd run dev:server
```

In a second terminal, build a debug APK configured for the laptop's current Wi-Fi address:

```powershell
flutter build apk --debug --target-platform android-arm64 --dart-define=API_BASE_URL=http://192.168.1.39:3000/api
```

Transfer `build\app\outputs\flutter-apk\app-debug.apk` to the phone (for example, using a cloud drive) and install it. Connect the phone to the same Wi-Fi network as the laptop, and keep the laptop and API running while using the app. The debug build allows HTTP for this local development setup; do not use this HTTP address for a public production build.

Check that the laptop's current IP address is `192.168.1.39` with `ipconfig`. If it differs, replace `192.168.1.39` in the build command with the laptop's Wi-Fi IPv4 address. With the API running, visiting `http://192.168.1.39:3000/api/health` from the phone's browser should return `{"ok":true}`.

If the phone cannot open that health URL, Windows Firewall may be blocking the API. In an elevated PowerShell, allow port 3000 only from devices on the laptop's current local subnet (adjust the addresses to match `ipconfig`):

```powershell
New-NetFirewallRule -DisplayName "TrackFlow API (Local Wi-Fi)" -Direction Inbound -Action Allow -Protocol TCP -LocalPort 3000 -LocalAddress 192.168.1.39 -RemoteAddress 192.168.1.0/24 -Profile Any
```

## Use the app away from the laptop

For use when the laptop is off or the phone is on a different network, deploy the API online. Installing the Flutter app by itself does not host its database or API.

1. Sign in to Render and create a Blueprint from the `cadusaleangelo78/APP_DEV_PROJECT` GitHub repository.
2. Review and approve the Blueprint. It creates the `trackflow-api-cadusaleangelo78` web service and a persistent disk for SQLite. The configured Starter service and disk are paid resources; review Render's current prices before approving.
3. Wait for deployment to finish. Open the service URL shown by Render followed by `/api/health` in a browser. Continue only when it returns `{"ok":true}`. The service URL is assigned by Render and cannot be used until this deployment succeeds.
4. From the project folder, build a release APK using the exact service URL shown in the Render dashboard:

```powershell
flutter build apk --release --dart-define=API_BASE_URL=https://YOUR-SERVICE.onrender.com/api
```

5. Transfer `build\app\outputs\flutter-apk\app-release.apk` to your Android phone (for example, download it from a cloud drive or GitHub release) and install it. USB debugging and the laptop's Wi-Fi are not required. The phone needs internet access to sync with TrackFlow; after syncing, previously loaded data remains available offline for viewing.

Keep the API service and its persistent disk active. The database is stored on the disk mounted at `/var/data`; redeploying the API will not erase account data. Never use an ephemeral disk for this database.

After signing in and loading your account while online, TrackFlow keeps encrypted copies of previously loaded account settings, dashboard totals, transactions, reports, and notifications in the device's secure storage. If the API or internet is unavailable, you can reopen and view that saved information. Offline data is read-only: signing in for the first time, changing data or settings, and other account actions require an internet connection. Reconnect and refresh to load the latest server data.

If the phone is connected to this computer by USB with USB debugging enabled, you can test without changing firewall settings:

```powershell
adb reverse tcp:3000 tcp:3000
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:3000/api
```

Keep the USB connection and API server running while using this USB-forwarded setup.

For the Android emulator, override the phone default with its special host address:

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api
```

For the iOS simulator, use a reachable HTTPS API URL (or configure an explicit local-network exception in the iOS runner):

```powershell
flutter run --dart-define=API_BASE_URL=https://your-api-host.example/api
```

For an iOS physical device or a production build, use an HTTPS API URL that the device can reach:

```powershell
flutter run --dart-define=API_BASE_URL=https://your-api-host.example/api
```

Do not enable cleartext traffic in a production build; configure HTTPS instead.

For the Windows desktop runner, use the local API address:

```powershell
flutter run -d windows --dart-define=API_BASE_URL=http://192.168.1.17:3000/api
```

## Password reset email

Production password-reset codes are sent using SMTP. Configure these environment variables for the API:

```text
SMTP_HOST=
SMTP_PORT=587
SMTP_SECURE=false
SMTP_USER=
SMTP_PASS=
SMTP_FROM=
```

For local development only, the reset API returns the temporary verification code in its response so the password-reset screens can be exercised without an email provider. Production refuses password resets until SMTP is configured.

## Project layout

```text
lib/main.dart       Flutter entry point and app/session startup
lib/screens.dart    Onboarding, authentication, dashboard, wallets, and reports
lib/settings_screen.dart Profile, preferences, notifications, FAQs, and support
lib/widgets.dart    Reusable TrackFlow widgets and finance formatting
lib/theme.dart      Material theme and app colors
lib/models.dart     User, wallet, and transaction models
lib/api.dart        HTTP API client and secure session-token storage
server/index.js     Express API and authentication middleware
server/auth.js      Account, session, and password-reset endpoints
server/account.js   User profile, settings, notifications, and feedback endpoints
server/finance.js   User-scoped wallet, transaction, and reporting endpoints
server/db.js        SQLite schema, indexes, and categories
```

## Data and security

- Account and financial records are persisted in SQLite and associated with the authenticated user.
- The mobile app stores an opaque API session token with `flutter_secure_storage`; every finance request is authorized by that token.
- Passwords are stored as scrypt hashes. Session tokens are stored as SHA-256 hashes in the database.
- Amounts are stored as integer cents to avoid floating-point balance drift.
- Bank cards are manually tracked accounts; only masked card details (last four digits) are stored. Never enter a full card number, PIN, CVV, or banking password.
- Account settings and notifications are stored per user. Analytics are calculated from the user's saved transactions.
- Wallets with transaction history cannot be deleted, protecting existing financial records.
