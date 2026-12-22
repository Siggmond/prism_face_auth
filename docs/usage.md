# Working with the dialog

Each attempt creates a new `LAContext`. The plugin checks for iPhone hardware, calls `canEvaluatePolicy`, requires `biometryType == .faceID`, then evaluates [deviceOwnerAuthenticationWithBiometrics](https://developer.apple.com/documentation/localauthentication/lapolicy/deviceownerauthenticationwithbiometrics). Only a successful native response can trigger `onVerified`. A local check verifies an enrolled face on this device. Your app still owns account sign-in, session expiry and access to protected data.

## When Face ID fails

Pass `onFailure` to either `PrismFaceButton` or `PrismFaceAuth.show` to receive a `FaceIdFailure`. [Nawa](../example/lib/main.dart) maps each case to a message below the button. For a normal cancellation, you can also leave the screen as it is.

| Failure | What to do |
| --- | --- |
| `unsupported` | Use an iPhone with Face ID. |
| `notEnrolled` | Set up Face ID in iPhone Settings. |
| `lockedOut` | Unlock the iPhone and retry Face ID. |
| `unavailable` | Check Face ID access in Settings and try again. |
| `rejected`, `cancelled` | Stay locked. Allow a new attempt. |
| `configuration` | Check the usage description and the prompt reason. |
| `busy` | Finish the current check first. |

## Coming from 2.1?

Remove the old `authenticate` and `onCancel` arguments. Pass `reason`, keep `onVerified`, and optionally handle `onFailure`. If your app still needs its own verifier, pin the Git dependency to v2.1.0.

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

Pass the labels with `PrismFaceButton(labels: labels, onVerified: openHome)`. Set `label` for the button text and `reason` for the native prompt separately.

## Use just the animation

`PrismFaceIndicator` draws whichever phase you give it. It doesn't start Face ID or verify anyone. Add an accessible status label beside it.

```dart
const PrismFaceIndicator(
  phase: PrismPhase.scanning,
  size: 180,
  accent: Color(0xFF62FA96),
  errorColor: Color(0xFFFF7587),
)
```

The available phases are `scanning`, `processing`, `success` and `failure`.

The success phase starts from a complete circle. It does not replay the face
scan. The ring glow and checkmark are drawn by the Flutter painter, so they
continue to work with Reduce Motion and custom labels.
