<h1 align="center">Prism Face Auth</h1>

<p align="center">
  A Flutter button that unlocks your app with Face ID on iPhone.
</p>

<p align="center">
  <a href="https://pub.dev/packages/prism_face_auth"><img alt="pub.dev" src="https://img.shields.io/pub/v/prism_face_auth?label=pub.dev&amp;color=087fbf"></a>
  <a href="https://github.com/Siggmond/prism_face_auth/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/Siggmond/prism_face_auth?label=release&amp;color=6256e8"></a>
  <a href="https://github.com/Siggmond/prism_face_auth/actions/workflows/flutter.yml"><img alt="Flutter tests and iPhone simulator" src="https://github.com/Siggmond/prism_face_auth/actions/workflows/flutter.yml/badge.svg?branch=main"></a>
  <a href="pubspec.yaml"><img alt="Flutter 3.35 or later" src="https://img.shields.io/badge/Flutter-3.35%2B-087fbf?logo=flutter&amp;logoColor=white"></a>
  <a href="ios/prism_face_auth.podspec"><img alt="iOS 13 or later" src="https://img.shields.io/badge/iOS-13%2B-252a34?logo=apple&amp;logoColor=white"></a>
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/license-MIT-208264"></a>
</p>

<p align="center">
  <a href="#add-it-to-your-app">Install</a> ·
  <a href="example/README.md">Run Nawa</a> ·
  <a href="doc/usage.md">Customize</a> ·
  <a href="CHANGELOG.md">Changelog</a>
</p>

<p align="center">
  <a href="https://github.com/Siggmond/prism_face_auth/raw/refs/heads/main/doc/nawa.mp4"><img src="doc/nawa.webp" width="240" alt="Nawa unlocks and a ribbon curls out of the green checkmark into the Nawa logo"></a>
</p>
<p align="center">
  <a href="https://github.com/Siggmond/prism_face_auth/raw/refs/heads/main/doc/nawa.mp4">Full demo (MP4)</a> · <a href="example/lib/main.dart">View the Flutter code</a><br>
  <sub>Nawa uses a simulated match in this recording. The system Face ID prompt appears on a real iPhone.</sub>
</p>

Tap the button and iOS checks Face ID. Once iOS confirms a match, the green checkmark draws and `onVerified` runs. You decide what opens next.

| If you want to… | Use |
| --- | --- |
| Add a ready-made button | [`PrismFaceButton`](#use-the-button) |
| Keep your own button and open the dialog | [`PrismFaceAuth.show`](#use-your-own-button) |
| Draw the face without starting Face ID | [`PrismFaceIndicator`](doc/usage.md#use-just-the-animation) |

## Add it to your app

You'll need Flutter 3.35 or later, Dart 3.9 or later, and an iPhone running iOS 13 or later with Face ID set up.

From the root of your Flutter app, run

```sh
flutter pub add prism_face_auth
```

<details>
<summary>Install the GitHub release instead</summary>

Add this to `pubspec.yaml` and run `flutter pub get`.

```yaml
dependencies:
  prism_face_auth:
    git:
      url: https://github.com/Siggmond/prism_face_auth.git
      ref: v3.3.0
```

</details>

In `ios/Runner/Info.plist`, put the following inside the main `<dict>`. Write a reason that makes sense for your app. iOS shows it when it asks for permission.

```xml
<key>NSFaceIDUsageDescription</key>
<string>Use Face ID to unlock your saved notes.</string>
```

Do a full rebuild after adding the plugin. Hot reload won't pick up the Swift code.

## Use the button

```dart
import 'package:flutter/material.dart';
import 'package:prism_face_auth/prism_face_auth.dart';

Widget unlockNotes(VoidCallback showNotes) {
  return PrismFaceButton(
    reason: 'Unlock your notes',
    onVerified: showNotes,
  );
}
```

## Use your own button

Call the dialog from an async `onPressed` handler.

```dart
final unlocked = await PrismFaceAuth.show(
  context,
  reason: 'Unlock your notes',
);

if (context.mounted && unlocked) {
  showNotes();
}
```

## When should I navigate?

The Face ID request starts as soon as the dialog appears. The animation runs for at least 2.2 seconds before the result appears. If that feels long for something you open often, pass `minimumScan: Duration.zero`. The dialog still waits for iOS.

When you're using the button, navigate in `onVerified`. That way the checkmark finishes drawing before the next screen comes in. With Reduce Motion enabled the dialog goes straight to the result.

## What gets verified?

[Apple's LocalAuthentication framework](https://developer.apple.com/documentation/localauthentication/lapolicy/deviceownerauthenticationwithbiometrics) checks a face enrolled on this iPhone. The mesh is the same bundled model for everyone. Prism never opens the camera or receives a face image.

Use it to unlock an existing session. Your app still decides who owns that session and when it expires. Cancelling, leaving the app during the check, or failing Face ID keeps the screen locked. There's no Touch ID or passcode fallback.

Pass an `onFailure` callback to show a useful message when Face ID is locked out or hasn't been set up. The [failure guide](doc/usage.md#when-face-id-fails) covers each result.

If you need your own verifier or support for other platforms, use [v2.1.0](https://github.com/Siggmond/prism_face_auth/tree/v2.1.0).

## The ribbon in the demo

The green check belongs to the widget. The ribbon that curls out of it belongs to [Nawa](example/lib/main.dart), so you can use the button without bringing Nawa's branding into your app. The example draws it in Flutter. No video plays at runtime.

[Watch the motion study](https://github.com/Siggmond/prism_face_auth/raw/refs/heads/main/doc/face-id-circle-check.mp4) · [Open the Blender file](https://github.com/Siggmond/prism_face_auth/raw/refs/heads/main/doc/face-id-circle-check.blend) · [Rebuild the scene](tool/blender_circle_check.py)

## Contributing

Found a problem? [Open an issue](https://github.com/Siggmond/prism_face_auth/issues/new/choose) with a small example. The [contributing guide](CONTRIBUTING.md) covers local tests, simulator checks and changes to the animation.

## License and credits

[MIT](LICENSE) for the code. The [MediaPipe face mesh](third_party/mediapipe/README.md) is licensed under [Apache 2.0](third_party/mediapipe/LICENSE). Nawa uses [Inter](example/fonts/OFL.txt).
