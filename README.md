# Prism Face Auth

A Face ID button for Flutter apps on iPhone. Once iOS confirms a match, the button draws a checkmark and calls `onVerified`.

<p align="center">
  <img src="docs/demo.gif" width="258" alt="Nawa unlocks and a ribbon curls out of the green checkmark into the Nawa logo">
</p>

This recording of [Nawa](example) uses a simulated match. On your iPhone, the system Face ID sheet can cover part of the animation.

## Add it to your app

You'll need Flutter 3.35 or later, Dart 3.9 or later, and an iPhone running iOS 13 or later with Face ID set up.

Add this to `pubspec.yaml` and run `flutter pub get`.

```yaml
dependencies:
  prism_face_auth:
    git:
      url: https://github.com/Siggmond/prism_face_auth.git
      ref: v3.3.0
```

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

Already have a button? Call the dialog from its `onPressed` handler.

```dart
final unlocked = await PrismFaceAuth.show(
  context,
  reason: 'Unlock your notes',
);

if (context.mounted && unlocked) {
  showNotes();
}
```

## A note on timing

The Face ID request starts as soon as the dialog appears. The animation runs for at least 2.2 seconds before the result appears. If that feels long for something you open often, pass `minimumScan: Duration.zero`. The dialog still waits for iOS.

When you're using the button, navigate in `onVerified`. That way the checkmark finishes drawing before the next screen comes in. With Reduce Motion enabled the dialog goes straight to the result.

## What gets verified?

[Apple's LocalAuthentication framework](https://developer.apple.com/documentation/localauthentication/lapolicy/deviceownerauthenticationwithbiometrics) checks a face enrolled on this iPhone. The mesh is the same bundled model for everyone. Prism never opens the camera or receives a face image.

Use it to unlock an existing session. Your app still decides who owns that session and when it expires. Cancelling, leaving the app during the check, or failing Face ID keeps the screen locked. There's no Touch ID or passcode fallback.

[Run Nawa](example/README.md) · [Handle errors and customize the dialog](docs/usage.md) · [Release notes](CHANGELOG.md)

If you need your own verifier or support for other platforms, use [v2.1.0](https://github.com/Siggmond/prism_face_auth/tree/v2.1.0).

## The ribbon in the demo

The green check belongs to the widget. The ribbon that curls out of it belongs to [Nawa](example/lib/main.dart), so you can use the button without bringing Nawa's branding into your app. The example draws it in Flutter. No video plays at runtime.

[Watch the motion study](docs/face-id-circle-check.mp4) · [Open the Blender file](docs/face-id-circle-check.blend) · [Rebuild the scene](tool/blender_circle_check.py)

## Credits

[MIT](LICENSE) for the code. The [MediaPipe face mesh](third_party/mediapipe/README.md) is licensed under [Apache 2.0](third_party/mediapipe/LICENSE). Nawa uses [Inter](example/fonts/OFL.txt).
