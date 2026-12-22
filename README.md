# Prism Face Auth for iPhone

[![Flutter checks](https://github.com/Siggmond/prism_face_auth/actions/workflows/flutter.yml/badge.svg?branch=main)](https://github.com/Siggmond/prism_face_auth/actions/workflows/flutter.yml)
[![Release](https://img.shields.io/github/v/release/Siggmond/prism_face_auth)](https://github.com/Siggmond/prism_face_auth/releases/latest)
[![License](https://img.shields.io/badge/license-MIT-5445E8)](LICENSE)

A Flutter sign-in button that verifies Face ID on iPhone through Apple's LocalAuthentication framework. The bundled 3D face animates while the user waits. iOS owns the biometric prompt and can cover the animation.

[Install](#install) · [Add the button](#add-the-button) · [Try Nawa](#run-nawa) · [Tests](#tests) · [Changelog](CHANGELOG.md)

<p align="center">
  <img src="docs/demo.gif" width="260" alt="Nawa on iPhone showing the animated Face ID button and success state">
</p>

*Flutter animation preview with a simulated result. The iOS system sheet appears separately on a phone.*

## Requirements

- iPhone with Face ID enrolled, iOS 13 or later. Touch ID, iPad, Mac, Android, web and device passcode fallback are unsupported.
- Flutter 3.35+ and Dart 3.9+. Use Xcode on macOS to build for iPhone.
- For a cross-platform UI with your own verifier, keep [version 2.1.0](https://github.com/Siggmond/prism_face_auth/tree/v2.1.0).

## Install

Add the dependency to your app's `pubspec.yaml` and run `flutter pub get`.

```yaml
dependencies:
  prism_face_auth:
    git:
      url: https://github.com/Siggmond/prism_face_auth.git
      ref: v3.0.0
```

Add your own localized purpose string inside the main dictionary in `ios/Runner/Info.plist`. The plugin checks for this key before asking iOS to authenticate.

```xml
<key>NSFaceIDUsageDescription</key>
<string>Use Face ID to unlock your account on this iPhone.</string>
```

Fully rebuild your app after adding the plugin. The first request can display an iOS permission alert. No camera permission or additional authentication package is required.

## Add the button

```dart
import 'package:flutter/material.dart';
import 'package:prism_face_auth/prism_face_auth.dart';

Widget unlockButton(VoidCallback openHome) {
  return PrismFaceButton(
    reason: 'Unlock your account with Face ID',
    onVerified: openHome,
    onFailure: (failure) => debugPrint(failure.name),
  );
}
```

The button ignores repeated taps while a check is pending. Change its key when switching accounts. To use your own button, await the same native check from a login screen.

```dart
final ok = await PrismFaceAuth.show(
  context,
  reason: 'Unlock your account with Face ID',
);
if (context.mounted && ok) openHome();
```

## What is checked

Each attempt creates a new `LAContext`. The plugin checks for iPhone hardware, calls `canEvaluatePolicy`, requires `biometryType == .faceID`, then evaluates [deviceOwnerAuthenticationWithBiometrics](https://developer.apple.com/documentation/localauthentication/lapolicy/deviceownerauthenticationwithbiometrics). Only a successful native response can trigger `onVerified`. A local check verifies an enrolled face on this device. Your app still owns account sign-in, session expiry and access to protected data.

| Failure | What to do |
| --- | --- |
| `unsupported` | Use an iPhone with Face ID. |
| `notEnrolled` | Set up Face ID in iPhone Settings. |
| `lockedOut` | Unlock the iPhone and retry Face ID. |
| `unavailable` | Check Face ID access in Settings and try again. |
| `rejected`, `cancelled` | Stay locked. Allow a new attempt. |
| `configuration` | Check the usage description and the prompt reason. |
| `busy` | Finish the current check first. |

## Migrating from 2.1

Remove the old `authenticate` and `onCancel` arguments. Pass `reason`, keep `onVerified`, and optionally handle `onFailure`. There is no developer-supplied success path in the Face ID dialog. The indicator alone is visual and never authorizes access.

## Customize

Pass `background` and `accent` to change the colors. Supply `labels` to translate the dialog. It uses the ambient text direction, announces status changes and respects the system reduced motion preference.

```dart
const labels = PrismLabels(
  scanning: 'جارٍ المسح',
  processing: 'جارٍ التحقّق',
  success: 'تم فتح القفل',
  failure: 'تعذّر التحقّق',
  cancel: 'إلغاء',
);
```

To control the phase yourself, embed this widget and update `phase` in your state. Add your own accessible status label beside it.

```dart
const PrismFaceIndicator(
  phase: PrismPhase.scanning,
  size: 180,
  accent: Color(0xFF62FA96),
  errorColor: Color(0xFFFF7587),
)
```

The available phases are `scanning`, `processing`, `success` and `failure`.

## Run Nawa

```sh
git clone https://github.com/Siggmond/prism_face_auth.git
cd prism_face_auth/example
flutter pub get
open ios/Runner.xcworkspace
```

Select your signing team and a unique bundle identifier in Xcode for physical devices. Run the app on an iPhone with Face ID enabled. Tap **Unlock with Face ID**, grant access and look at the phone. Use **Lock Nawa** to repeat. The example locks again when backgrounded.

## Tests

```sh
flutter pub get
(cd example && flutter pub get)
dart analyze lib test example/lib example/test example/integration_test
flutter test
cd example
flutter test
```

The widget tests use mock channel responses. [GitHub Actions](.github/workflows/flutter.yml) also builds Nawa for iPhone, installs a test entry point on an iPhone simulator, and drives enrollment and matching with AppleSimulatorUtils. Simulator events validate the native integration without testing physical TrueDepth hardware. Run on a signed device before shipping.

The [iPhone simulator test run](https://github.com/Siggmond/prism_face_auth/actions/runs/51186246229/job/158093419699) exercised the Nawa button using the native plugin.

| Simulator event | Observed result |
| --- | --- |
| No face enrolled | Nawa stayed locked and showed setup instructions. |
| Matching face | Nawa unlocked. Tapping **Lock Nawa** returned to the login screen. |
| Nonmatching face | Nawa stayed locked during the retry window. |

## Credits and licenses

The Dart code is available under the [MIT license](LICENSE). The unmodified [MediaPipe canonical face](third_party/mediapipe/README.md) is distributed under [Apache 2.0](third_party/mediapipe/LICENSE). The example uses [Inter](example/fonts/OFL.txt) under the SIL Open Font License.
