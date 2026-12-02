# TrackFlow

TrackFlow is a personal finance tracker that stores data locally on the device. It does not require an account, API server, laptop, or internet connection.

## Run the app

Requirements: Flutter 3.27 or newer and Dart 3.6 or newer.

```powershell
flutter pub get
flutter run
```

For Android, build an APK and install it on the phone without USB debugging:

```powershell
flutter build apk --release --target-platform android-arm64
```

The APK is at `build\app\outputs\flutter-apk\app-release.apk`. Transfer it to the phone and install it. Building requires a computer, but the installed app does not need to connect to that computer.

## Local data and privacy

- Wallets, transactions, profile preferences, and notifications are saved in encrypted device storage.
- Data stays on this device. It is not uploaded, synchronized to other devices, or recoverable if app data is cleared or the app is uninstalled.
- The first launch lets you register a local account, then sign in with it without internet.
- The local password is stored as a salted password hash in encrypted device storage. Password recovery is not available for local accounts; keep your password safe.
- The previous server account is separate; its data is not automatically copied to this local profile.
- Do not enter full card numbers, PINs, CVVs, or banking passwords.

## Project layout

```text
lib/main.dart       Flutter entry point and local app startup
lib/screens.dart    Onboarding, finance dashboard, wallets, and reports
lib/settings_screen.dart Local profile, preferences, notifications, and FAQs
lib/widgets.dart    Reusable TrackFlow widgets and finance formatting
lib/theme.dart      Material theme and app colors
lib/models.dart     User, wallet, and transaction models
lib/api.dart        Local encrypted storage and finance operations
server/             Legacy API source; not required by the local app
```
