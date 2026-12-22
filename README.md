# Prism Face Auth

A Flutter unlock dialog with an animated 3D face. Your app handles verification. The dialog animates the result.

<p align="center">
  <img src="docs/demo.gif" width="270" alt="Animation preview from the original example, showing the rotating face and success check">
</p>

**The 3D face is an animation.** This package does not scan faces, request permissions, inspect device sensors or store biometric data. Try the Nawa demo with simulated outcomes.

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

Import `package:prism_face_auth/prism_face_auth.dart` and place this button in your login screen. Replace `auth.verify` and `openHome` with your app’s functions.

```dart
PrismFaceButton(
  authenticate: auth.verify,
  onVerified: openHome,
  label: 'Sign in',
)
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

From the repository root, run the following commands.

```sh
flutter pub get
dart analyze
flutter test
cd example
flutter pub get
flutter test
```

## Credits and licenses

The Dart code is available under the [MIT license](LICENSE). The unmodified [MediaPipe canonical face](third_party/mediapipe/README.md) is distributed under [Apache 2.0](third_party/mediapipe/LICENSE). The example uses [Inter](example/fonts/OFL.txt) under the SIL Open Font License.
