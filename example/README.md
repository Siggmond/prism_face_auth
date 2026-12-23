# Nawa

A one-screen Flutter example for [Prism Face Auth](../README.md). The [login screen](lib/main.dart) shows how to handle a failed check, open the next view after success and lock again when the app goes into the background.

## Run it on your iPhone

On a Mac with Flutter and Xcode installed, start in the root of the repository.

```sh
cd example
flutter pub get
open ios/Runner.xcworkspace
```

In Xcode, select the Runner target. Under Signing & Capabilities, choose your team and a bundle identifier you control. Pick your iPhone and run the app.

Tap **Unlock with Face ID** and allow access. Once you're in, tap **Lock Nawa** to try again. You can also switch to another app and come back to check that Nawa has locked.

## Run the tests

From the repository root, run the following checks.

```sh
flutter pub get
(cd example && flutter pub get)
dart analyze lib test example/lib example/test example/integration_test
flutter test
cd example
flutter test
```

Widget tests use a mock channel. The [simulator test](integration_test/face_id_test.dart) taps the same button and uses the Swift plugin. [GitHub Actions](../.github/workflows/flutter.yml) sets up the simulator and sends biometric events with AppleSimulatorUtils.

To test manually in Simulator, turn on **Features → Face ID → Enrolled**. Tap the button in Nawa, then choose **Matching Face** or **Non-matching Face**. Turn enrollment off to check the setup message. These events let you test the flow without a physical TrueDepth camera.

## Record the preview

From `example/`, run `flutter test --dart-define=RECORD=true test/demo_test.dart`. The test writes PNG frames under `frames/` with a simulated match. The recording doesn't contain the system permission sheet.

## Edit the ribbon

In `lib/main.dart`, `_Waves` paints the login header and `_Ribbon` draws the transition after verification. The ribbon follows a Bézier path relative to the checkmark. Its head and tail travel at different speeds.

The [Blender scene](../docs/face-id-circle-check.blend) uses the same guide. Open it in Blender 5.3 and scrub the timeline from frame 28 to 61. To render the saved scene from the repository root, run the following command.

```sh
blender -b docs/face-id-circle-check.blend -P tool/blender_render.py
```

The PNG sequence lands in `build/nawa-reference/`. To regenerate the scene itself, edit the guide in `tool/blender_circle_check.py` and run `blender -b -P tool/blender_circle_check.py`. This overwrites the saved scene.
