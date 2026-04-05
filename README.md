# App Name

A Flutter application for media analysis. Upload a photo, video, or paste a URL to get a verdict with a full breakdown.

---

## Prerequisites

Make sure you have the following installed before you begin:

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (version 3.5.4 or higher)
- [Git](https://git-scm.com/)
- **For Android:** Android Studio + Android SDK
- **For iOS:** A Mac with Xcode 15+ installed

Verify your Flutter setup is working:
```bash
flutter doctor
```
All checkmarks should be green (or at minimum Android and iOS toolchains).

---

## Getting the Code

```bash
git clone https://github.com/YOUR_USERNAME/YOUR_REPO_NAME.git
cd YOUR_REPO_NAME
flutter pub get
```

---

## Running on Android

### Option 1 — Build a release APK and install manually

```bash
flutter build apk --release
```

The APK will be at:
```
build/app/outputs/flutter-apk/app-release.apk
```

Transfer this file to your Android phone and open it to install. You may need to enable **"Install from unknown sources"** in your phone settings.

---

### Option 2 — Run directly on a connected Android phone

1. On your phone: go to **Settings → Developer Options** and enable **USB Debugging**
2. Connect your phone via USB
3. Run:
```bash
flutter devices        # confirm your phone is listed
flutter run
```

---

## Running on iOS

> iOS builds require a Mac with Xcode installed.

### Option 1 — Run on a connected iPhone (development)

1. Open Xcode once and sign in with your Apple ID under **Xcode → Settings → Accounts**
2. Connect your iPhone via USB
3. Run:
```bash
flutter devices        # confirm your iPhone is listed
flutter run
```

If you get a signing error, open the iOS project in Xcode to set your team:
```bash
open ios/Runner.xcworkspace
```
Go to **Runner → Signing & Capabilities** and select your Apple ID team.

---

### Option 2 — Build a release IPA (for TestFlight / App Store)

```bash
flutter build ios --release
```

Then open Xcode:
```bash
open ios/Runner.xcworkspace
```

In Xcode: **Product → Archive → Distribute App → TestFlight** (or Ad Hoc for direct install).

---

### Option 3 — Build without a Mac (using a CI service)

If you don't have a Mac, you can use [Codemagic](https://codemagic.io) (free tier available) to build the IPA in the cloud. A `codemagic.yaml` config is included in this repo.

---

## Project Structure

```
lib/
  main.dart                  — app entry point, onboarding flag check
  screens/
    onboarding_screen.dart   — first-launch 3-page intro
    home_screen.dart         — upload UI, media picker, URL input
    analyzing_screen.dart    — loading screen, triggers API call
    result_screen.dart       — verdict, confidence, layer breakdown
  services/
    api_service.dart         — all HTTP calls to the backend API
  theme/
    app_theme.dart           — colors, typography, transitions
```

---

## Connecting to a Backend

The app posts media to a REST API. To connect your own backend, open `lib/services/api_service.dart` and replace the placeholder URL:

```dart
defaultValue: 'https://your-api-endpoint.com/api', // ← change this
```

Or pass it at build time without touching the code:
```bash
flutter build apk --release --dart-define=API_BASE_URL=https://your-backend.com/api
```

### Expected API response format

The backend should return JSON in this shape:

```json
{
  "verdict": "AI-Generated",
  "confidence": 0.91,
  "summary": "One or two sentence explanation shown to the user.",
  "layers": {
    "layer1": { "layer_status": "ai", "details": "..." },
    "layer2": { "layer_status": "normal", "details": "..." }
  }
}
```

---

## Dependencies

| Package | Purpose |
|---|---|
| `dio` | HTTP client with retry and multipart support |
| `image_picker` | Pick photos/videos from gallery or camera |
| `video_thumbnail` | Extract frames from video at specific timestamps |
| `video_player` | Get video duration for frame position calculation |
| `flutter_image_compress` | Resize large images before upload |
| `shared_preferences` | Store one-time onboarding flag |

---

## Troubleshooting

**`flutter pub get` fails**
Make sure your Flutter SDK is on PATH and run `flutter doctor`.

**Android: app installs but crashes immediately**
Check that USB debugging is on and run `flutter logs` to see the error.

**iOS: "Untrusted Developer" alert on phone**
Go to **Settings → General → VPN & Device Management** and trust your developer certificate.

**iOS build fails with signing error**
Open `ios/Runner.xcworkspace` in Xcode → select your team under **Signing & Capabilities**.
