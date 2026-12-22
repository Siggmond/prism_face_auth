# Prism Face Auth

A Flutter unlock dialog with an animated 3D face. Call the system biometric prompt on iOS or Android, or connect your own verifier.

<p align="center">
  <img src="docs/demo.gif" width="270" alt="Animation preview from the original example, showing the rotating face and success check">
</p>

The GIF previews the original animation. The Nawa mobile example now requires a successful device biometric check. The system prompt can cover the animation.

## Install from GitHub

Add this dependency to your Flutter app’s `pubspec.yaml` and run `flutter pub get`.

```yaml
dependencies:
  prism_face_auth:
    git:
      url: https://github.com/Siggmond/prism_face_auth.git
      ref: v1.1.0
```

Requires Flutter 3.35+ and Dart 3.9+. Follow the native setup below for every app that uses the dialog.

## Unlock with device biometrics

```dart
import 'package:flutter/material.dart';
import 'package:prism_face_auth/prism_face_auth.dart';

Future<void> unlock(BuildContext context, VoidCallback onVerified) async {
  final verified = await PrismFaceAuth.showBiometrics(
    context,
    localizedReason: 'Verify your identity to unlock this app',
    onError: (code) => debugPrint('Biometric verification failed ($code)'),
  );
  if (context.mounted && verified) onVerified();
}
```

The [local_auth 2.3 system prompt](https://pub.dev/packages/local_auth/versions/2.3.0) requests biometrics only. The phone chooses an enrolled biometric, which can be Face ID or Touch ID on iOS, or an eligible face or fingerprint sensor on Android. It never accepts a device PIN or pattern as a substitute. Use a generic button label unless you know the available modality.

Rejection, unsupported platforms, cancelled requests, overlapping prompts, missing enrollment and lockouts return `false`. The optional `onError` callback reports plugin error codes. The widget neither accesses the camera nor stores a face template. The moving mesh is an offline visual effect. A successful check verifies a biometric enrolled on this device. Your application handles account authentication, session expiration and access control.

### iOS

Add the following entry inside the top-level dictionary of `ios/Runner/Info.plist`. Adapt and localize the purpose text for your app.

```xml
<key>NSFaceIDUsageDescription</key>
<string>Use Face ID to unlock Nawa.</string>
```

See the [iOS setup](https://pub.dev/packages/local_auth_darwin) and sign the app with your own team in Xcode.

### Android

1. Add `<uses-permission android:name="android.permission.USE_BIOMETRIC" />` directly under `<manifest>` in `android/app/src/main/AndroidManifest.xml`.
2. Make `MainActivity` extend `io.flutter.embedding.android.FlutterFragmentActivity`.
3. Use an AppCompat parent such as `Theme.AppCompat.DayNight.NoActionBar` for `LaunchTheme` in both `values` and `values-night`. See the [Android setup](https://pub.dev/packages/local_auth_android).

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

The [mobile example](example) includes Android and iOS runners. Enroll a biometric on the phone first.

```sh
git clone https://github.com/Siggmond/prism_face_auth.git
cd prism_face_auth/example
flutter pub get
flutter run
```

Choose **Unlock with biometrics**. Cancel the system prompt and confirm the app stays locked. Then authenticate and confirm Nawa opens. Tap **Lock Nawa** to repeat. Backgrounding the app locks it again. The web build only previews the animated mesh and offers no unlock action.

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
