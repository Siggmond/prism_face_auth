# Prism Face Auth

[![Flutter checks](https://github.com/Siggmond/prism_face_auth/actions/workflows/flutter.yml/badge.svg?branch=main)](https://github.com/Siggmond/prism_face_auth/actions/workflows/flutter.yml)
[![Release](https://img.shields.io/github/v/release/Siggmond/prism_face_auth)](https://github.com/Siggmond/prism_face_auth/releases/latest)
[![License](https://img.shields.io/badge/license-MIT-5445E8)](LICENSE)

A Flutter sign-in button with a rotating 3D face. Connect your verification function and the widget handles progress, success, failure and cancellation.

[Install](#install-from-github) · [Connect your app](#add-a-sign-in-button) · [Try Nawa](#run-nawa) · [Changelog](CHANGELOG.md)

<p align="center">
  <img src="docs/demo.gif" width="260" alt="Nawa demo showing the sign-in screen, rotating face mesh and simulated success check">
</p>

```dart
PrismFaceButton(
  authenticate: auth.verify,
  onVerified: openHome,
)
```

**The face is an offline animation.** Your app provides the identity check. The widget never opens the camera, requests biometric permissions or stores face data. The preview above uses simulated results.

| What you need | Flutter API |
| --- | --- |
| A ready-made sign-in button | [`PrismFaceButton`](#add-a-sign-in-button) |
| A dialog launched from your own UI | [`PrismFaceAuth.show`](#open-the-dialog-from-an-existing-button) |
| Just the animated mesh and status | [`PrismFaceIndicator`](#customize) |

## Install from GitHub

Add this dependency to your Flutter app’s `pubspec.yaml` and run `flutter pub get`.

```yaml
dependencies:
  prism_face_auth:
    git:
      url: https://github.com/Siggmond/prism_face_auth.git
      ref: v2.1.0
```

Requires Flutter 3.35+ and Dart 3.9+.

## Add a sign-in button

Import the package and connect the button to your login screen. This example accepts the verifier and the action to run after success.

```dart
import 'package:flutter/material.dart';
import 'package:prism_face_auth/prism_face_auth.dart';

Widget signInButton({
  required Future<bool> Function() verify,
  required VoidCallback openHome,
}) {
  return PrismFaceButton(
    authenticate: verify,
    onVerified: openHome,
    label: 'Sign in',
  );
}
```

- `authenticate` must return a `Future<bool>`. Return `true` only when your provider has verified the current user. The button waits for the result and ignores repeated taps while a check is pending.
- `onVerified` runs once after success. A rejection, thrown error, cancellation or system back leaves the user on the login screen.
- If your provider supports cancellation, pass `onCancel: auth.cancel`. A late response cannot turn a cancelled attempt into a success.

Your app chooses the provider and configures permissions, enrollment, fallback methods and session handling. If the active account can change during verification, set `key: ValueKey(accountId)` on the button.

To try your provider in the [Nawa example](example/lib/main.dart), replace the default `runApp` call with the following after initializing your provider.

```dart
runApp(NawaDemo.connected(authenticate: auth.verify));
```

This hides the sample login and simulation controls. Only your verifier can open the welcome screen. The default `NawaDemo()` remains an offline preview.

## Upgrading from 1.1

Version 2 removes `PrismFaceAuth.showBiometrics` and the dependency on `local_auth`. Replace calls to that method with `PrismFaceAuth.show` and pass your verification function as `authenticate`. Existing calls to `show` keep working.

If you use device biometrics, add your chosen provider to your own app. Configure its platform permissions, enrollment checks, accepted methods and fallback rules there. Handle account access and session expiry in your app. A face animation alone cannot tell you which sensor verified the user.

## Open the dialog from an existing button

Pass a function that returns `true` only after your app verifies the user. Supply a cancellation handler if your provider can stop a pending request.

```dart
import 'package:flutter/material.dart';
import 'package:prism_face_auth/prism_face_auth.dart';

Widget unlockButton(
  BuildContext context, {
  required Future<bool> Function() verify,
  required VoidCallback onVerified,
  Future<void> Function()? stop,
}) {
  return OutlinedButton.icon(
    icon: const PrismFaceIcon(),
    label: const Text('Unlock'),
    onPressed: () async {
      final ok = await PrismFaceAuth.show(
        context,
        authenticate: verify,
        onCancel: stop,
        accent: const Color(0xFF62FA96),
        minimumScan: const Duration(milliseconds: 1400),
      );
      if (context.mounted && ok) onVerified();
    },
  );
}
```

The dialog calls `authenticate` once when it appears. It waits for both the result and the minimum scan duration. Only a positive result can complete the success sequence. Rejection, exceptions, Cancel and system back return `false`. A late result after dismissal is ignored. Handle provider errors inside your callback if you need specific recovery messages.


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

The [Nawa example](example/lib/main.dart) simulates a login screen. It runs without biometric enrollment. Use sample details only.

```sh
git clone https://github.com/Siggmond/prism_face_auth.git
cd prism_face_auth/example
flutter pub get
flutter run
```

Choose **Preview face animation** to see the success state. Tap **Log out**, enable **Simulate a failed scan** and try again to see the failure state. Both outcomes are simulated. Use your own verification callback in production.

## Test

Run the same checks as [GitHub Actions](.github/workflows/flutter.yml) from the repository root.

```sh
flutter pub get
(cd example && flutter pub get)
dart analyze lib test example/lib example/test
flutter test
cd example
flutter test
flutter build web --release
```

## Credits and licenses

The Dart code is available under the [MIT license](LICENSE). The unmodified [MediaPipe canonical face](third_party/mediapipe/README.md) is distributed under [Apache 2.0](third_party/mediapipe/LICENSE). The example uses [Inter](example/fonts/OFL.txt) under the SIL Open Font License.
