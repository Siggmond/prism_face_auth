# Prism Face Auth

A Flutter dialog that animates a smile into a rotating 3D face mesh, then draws a check or a cross. Use the complete dialog or embed the indicator in your own screen.

<p align="center">
  <img src="docs/demo.gif" width="300" alt="Prism login demo showing the rotating face, verification ring, check and welcome screen">
</p>

**Prism handles presentation.** Your app supplies the authentication result. The wireframe is a bundled, generic face. Prism never opens the camera, reads a biometric template or makes a network request. A native authentication prompt can appear over the animation.

## Install from GitHub

Add this dependency to your Flutter app’s `pubspec.yaml` and run `flutter pub get`.

```yaml
dependencies:
  prism_face_auth:
    git:
      url: https://github.com/Siggmond/prism_face_auth.git
      ref: v1.0.0
```

Requires Flutter 3.27+ and Dart 3.6+. The package depends only on the Flutter SDK.

## Connect your authentication provider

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

Use your existing device authentication integration or a plugin such as [local_auth](https://pub.dev/packages/local_auth). Follow its platform setup and choose a button label appropriate to the methods your app allows. Keep session management in your app.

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

## Run the example

```sh
git clone https://github.com/Siggmond/prism_face_auth.git
cd prism_face_auth/example
flutter pub get
flutter run -d chrome
```

Tap **Continue with Face ID** to preview success. Log out, enable **Simulate a failed scan** and try again. You can also cancel during the scan. Both login paths are simulations. Use sample text only. The demo does not store credentials or create an account.

For a mobile runner, generate the platform projects from the example directory with `flutter create --platforms=android,ios .`, then use `flutter run` on a configured device.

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
