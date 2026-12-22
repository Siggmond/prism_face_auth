## 2.1.0

- Added `PrismFaceButton` with required `authenticate` and `onVerified` callbacks and optional cancellation.
- Added `NawaDemo.connected` to test a verifier without enabling simulated login.

## 2.0.0

- Removed the built-in `showBiometrics` method and `local_auth` dependency. Pass your app’s verifier to `PrismFaceAuth.show`.
- Removed biometric permissions and device setup from the Nawa example. Preview success and failure without using a sensor.

## 1.1.0

- Added PrismFaceAuth.showBiometrics for native iOS and Android verification with local_auth.
- Added native Nawa runners and a device-only unlock flow. The web preview only shows the animation.
- Kept the custom verifier API. Updated the Flutter and Dart minimum versions.

## 1.0.0

- Added the dialog, standalone face indicator and button icon.
- Bundled the MediaPipe canonical mesh for offline rendering.
- Added callback-based verification, cancellation, translated labels and reduced motion.
- Included a login example and widget tests.
