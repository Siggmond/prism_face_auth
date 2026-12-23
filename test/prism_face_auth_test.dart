import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_face_auth/prism_face_auth.dart';

const channel = MethodChannel('dev.siggmond/prism_face_id');
void mockNative(Future<bool> Function() verify, {VoidCallback? cancel}) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'cancel') {
          cancel?.call();
          return null;
        }
        expect(call.method, 'verify');
        return await verify() ? 'verified' : 'rejected';
      });
}

void main() {
  for (final outcome in ['success', 'failure', 'error', 'cancel']) {
    testWidgets('PrismFaceButton with a pending verifier: $outcome', (
      tester,
    ) async {
      final result = Completer<bool>();
      int requests = 0, verified = 0, cancelled = 0;
      mockNative(() {
        requests++;
        return result.future;
      }, cancel: () => cancelled++);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: PrismFaceButton(onVerified: () => verified++)),
        ),
      );
      final press = tester
          .widget<OutlinedButton>(find.byType(OutlinedButton))
          .onPressed!;
      press();
      press();
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
      expect(requests, 1);
      expect(verified, 0);
      if (outcome == 'cancel') {
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        result.complete(true);
      } else if (outcome == 'error') {
        result.completeError(PlatformException(code: 'offline'));
      } else {
        result.complete(outcome == 'success');
      }
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(verified, outcome == 'success' ? 1 : 0);
      expect(cancelled, outcome == 'cancel' ? 1 : 0);
      expect(
        tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
        isNotNull,
      );
    });
  }

  Future<BuildContext> host(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('Login'))),
    );
    return tester.element(find.text('Login'));
  }

  Future<void> advance(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2300));
    expect(find.text('Processing'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  }

  for (final accepted in [true, false]) {
    testWidgets('Only a verified result unlocks ($accepted)', (tester) async {
      final context = await host(tester);
      var requests = 0;
      var cancelled = false;
      mockNative(() async {
        requests++;
        return accepted;
      }, cancel: () => cancelled = true);
      final result = PrismFaceAuth.show(context);
      await advance(tester);
      expect(
        find.text(accepted ? 'Unlocked' : 'Not recognized'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(await result, accepted);
      expect(requests, 1);
      expect(cancelled, isFalse);
      expect(find.byType(PrismFaceIndicator), findsNothing);
    });
  }

  for (final back in [false, true]) {
    testWidgets('Cancel ignores a late response, system back = $back', (
      tester,
    ) async {
      final context = await host(tester);
      final pending = Completer<bool>();
      var cancellations = 0;
      mockNative(() => pending.future, cancel: () => cancellations++);
      final result = PrismFaceAuth.show(
        context,
        labels: const PrismLabels(cancel: 'Stop'),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Scanning'), findsOneWidget);
      if (back) {
        await tester.binding.handlePopRoute();
      } else {
        await tester.tap(find.text('Stop'));
      }
      pending.complete(true);
      await tester.pumpAndSettle();
      expect(await result, isFalse);
      expect(cancellations, 1);
      expect(find.text('Login'), findsOneWidget);
    });
  }

  testWidgets(
    'Backgrounding during the success animation discards verification',
    (tester) async {
      final context = await host(tester);
      mockNative(() async => true);
      final result = PrismFaceAuth.show(context);
      await advance(tester);
      expect(find.text('Unlocked'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(await result, isFalse);
    },
  );

  testWidgets(
    'The button waits for the checkmark before opening the next screen',
    (tester) async {
      mockNative(() async => true);
      var opens = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PrismFaceButton(
              minimumScan: Duration.zero,
              onVerified: () => opens++,
            ),
          ),
        ),
      );
      await tester.tap(find.byType(PrismFaceButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(find.text('Processing'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 420));
      expect(find.text('Unlocked'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 810));
      expect(opens, 0);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(opens, 1);
    },
  );

  testWidgets('Provider exceptions fail closed', (tester) async {
    final context = await host(tester);
    mockNative(() => throw PlatformException(code: 'Unavailable'));
    final result = PrismFaceAuth.show(context);
    await advance(tester);
    expect(find.text('Not recognized'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(await result, isFalse);
  });

  testWidgets('Immediate cancellation stops the minimum scan timer', (
    tester,
  ) async {
    final context = await host(tester);
    mockNative(() async => true);
    final result = PrismFaceAuth.show(context);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await result, isFalse);
  });

  testWidgets('Reduced motion and translated text fit a small display', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(290, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: true,
            textScaler: const TextScaler.linear(1.6),
          ),
          child: child!,
        ),
        home: const Scaffold(body: Text('Login')),
      ),
    );
    final context = tester.element(find.text('Login'));
    mockNative(() async => true);
    final result = PrismFaceAuth.show(
      context,
      labels: const PrismLabels(success: 'تم التحقّق بنجاح'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.text('تم التحقّق بنجاح'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(await result, isTrue);
  });
}
