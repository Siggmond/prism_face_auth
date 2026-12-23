# Contributing to Prism Face Auth

A small reproduction is the fastest way to explain a bug. Include your Flutter version, the iPhone model, the iOS version and whether you used Simulator. Leave out faces, account details, signing files and private logs.

## Find the right file

| Change | Start here |
| --- | --- |
| Native Face ID checks | [Swift plugin](ios/prism_face_auth/Sources/prism_face_auth/PrismFaceAuthPlugin.swift) |
| Dialog lifecycle and callbacks | [prism_face_auth.dart](lib/prism_face_auth.dart) |
| Button behavior | [face_button.dart](lib/src/face_button.dart) |
| Scanning and confirmation | [face_painter.dart](lib/src/face_painter.dart) and [confirmation.dart](lib/src/confirmation.dart) |
| Nawa’s ribbon and login screen | [example/lib/main.dart](example/lib/main.dart) |

## Check your change

From the repository root, run these commands in a POSIX shell.

```sh
flutter pub get
(cd example && flutter pub get)
dart format --output=none --set-exit-if-changed lib test example/lib example/test example/integration_test
dart analyze lib test example/lib example/test example/integration_test
flutter test
(cd example && flutter test)
```

For a bug fix, add a test that fails before the change. The Flutter tests mock the platform response. For native changes, use the [iPhone and Simulator instructions](example/README.md#run-the-tests) to check a match, a rejection and a device with no face enrolled.

For visual changes, include a short recording in the pull request. Check Reduce Motion and an iPhone with a top inset. You can [record a simulated match](example/README.md#record-the-preview) without filming anyone.

Keep the success check tied to a verified response. Cancelling or leaving the app during a check should keep the screen locked. Nawa’s colors and ribbon belong in the example.
