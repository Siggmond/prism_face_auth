## 3.3.0

- Fixed a checkmark appearing during processing, including on failed attempts. The neutral ring now lasts 420 ms and the check draws once, only on success.
- In Nawa, the ribbon leaves the green circle and curls into the logo. The header fades in place. Reduce Motion skips the ribbon.
- Added the full Blender motion study and refreshed the in-app recording.

## 3.2.0

- Starts the confirmation phase from a complete circle instead of morphing the
  face into the circle.
- Added a Blender reference scene and a rendered circle-to-check preview.

## 3.1.0

- The mesh now gathers into a ring from the last visible angle of the face. The checkmark draws over a filled circle and settles before the dialog closes.
- Shortened the transition to the result from 980 to 720 ms. Reduce Motion skips the animation.
- The Face ID policy and public API are unchanged.

## 3.0.0

- Switched authentication to iPhone Face ID through Apple's LocalAuthentication framework. Requires iOS 13+ and `NSFaceIDUsageDescription`.
- Replaced the custom verifier with the native Face ID flow. Use `reason` and `onFailure` for the system prompt and recovery.
- Replaced the Nawa login simulation with a Face ID screen and automatic relocking on background.
- Added an iPhone simulator integration test and an unsigned physical-device build to CI.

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
