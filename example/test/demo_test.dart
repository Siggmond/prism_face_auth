import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth_platform_interface/local_auth_platform_interface.dart';
import 'package:prism_example/main.dart';
import 'package:prism_face_auth/prism_face_auth.dart';

class _Device extends LocalAuthPlatform {
  late final response = Completer<bool>();
  int requests = 0;
  int cancellations = 0;
  AuthenticationOptions? options;
  String? reason;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    required Iterable<AuthMessages> authMessages,
    AuthenticationOptions options = const AuthenticationOptions(),
  }) {
    requests++;
    this.options = options;
    reason = localizedReason;
    return response.future;
  }

  @override
  Future<bool> stopAuthentication() async {
    cancellations++;
    return true;
  }
}

void main() {
  late _Device device;
  setUp(() {
    final original = LocalAuthPlatform.instance;
    device = _Device();
    LocalAuthPlatform.instance = device;
    addTearDown(() {
      LocalAuthPlatform.instance = original;
    });
  });

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(const NawaDemo());
    expect(find.byType(TextFormField), findsNothing);
    await tester.tap(find.text('Unlock with biometrics'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(device.requests, 1);
    expect(device.options!.biometricOnly, isTrue);
    expect(device.options!.stickyAuth, isFalse);
    expect(device.options!.sensitiveTransaction, isTrue);
    expect(device.reason, contains('Nawa'));
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  }

  void testDevice(String name, WidgetTesterCallback run,
      {TargetPlatform platform = TargetPlatform.android}) {
    testWidgets(name, run,
        variant: TargetPlatformVariant(<TargetPlatform>{platform}));
  }

  testDevice('A positive system response unlocks and can be relocked',
      (tester) async {
    await start(tester);
    expect(find.text('Lock Nawa'), findsNothing);
    device.response.complete(true);
    await finish(tester);
    await tester.tap(find.text('Lock Nawa'));
    await tester.pumpAndSettle();
    expect(find.text('Nawa is locked'), findsOneWidget);
  });

  testDevice('iOS rejection leaves Nawa locked', (tester) async {
    await start(tester);
    device.response.complete(false);
    await finish(tester);
    expect(find.text('Lock Nawa'), findsNothing);
    expect(find.text('Nawa is still locked.'), findsOneWidget);
  }, platform: TargetPlatform.iOS);

  testDevice('Cancelling stops the prompt and ignores a late positive result',
      (tester) async {
    await start(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(device.cancellations, 1);
    device.response.complete(true);
    await finish(tester);
    expect(find.text('Lock Nawa'), findsNothing);
  });

  testDevice('A second request cannot open an overlapping prompt',
      (tester) async {
    await start(tester);
    final context = tester.element(find.text('Scanning'));
    final result =
        await PrismFaceAuth.showBiometrics(context, localizedReason: 'Second');
    expect(result, isFalse);
    expect(device.requests, 1);
    device.response.complete(false);
    await finish(tester);
  });

  testDevice('Missing enrollment fails closed and explains setup',
      (tester) async {
    await start(tester);
    device.response.completeError(PlatformException(code: 'NotEnrolled'));
    await finish(tester);
    expect(find.text('Lock Nawa'), findsNothing);
    expect(find.textContaining('Set up biometrics'), findsOneWidget);
  });

  testDevice('Unsupported platforms never call the device', (tester) async {
    await tester.pumpWidget(const NawaDemo());
    await tester.tap(find.text('Unlock with biometrics'));
    await tester.pumpAndSettle();
    expect(device.requests, 0);
    expect(find.text('Lock Nawa'), findsNothing);
  }, platform: TargetPlatform.windows);

  testDevice('Backgrounding Nawa locks it again', (tester) async {
    await start(tester);
    device.response.complete(true);
    await finish(tester);
    expect(find.text('Lock Nawa'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Nawa is locked'), findsOneWidget);
  });
}
