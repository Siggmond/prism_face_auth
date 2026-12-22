import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_face_auth/prism_face_auth.dart';

void main() {
  Future<BuildContext> host(WidgetTester tester) async {
    await tester
        .pumpWidget(const MaterialApp(home: Scaffold(body: Text('Login'))));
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
      final result = PrismFaceAuth.show(context, authenticate: () async {
        requests++;
        return accepted;
      }, onCancel: () {
        cancelled = true;
      });
      await advance(tester);
      expect(
          find.text(accepted ? 'Unlocked' : 'Not recognized'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(await result, accepted);
      expect(requests, 1);
      expect(cancelled, isFalse);
      expect(find.byType(PrismFaceIndicator), findsNothing);
    });
  }

  for (final back in [false, true]) {
    testWidgets('Cancel ignores a late response, system back = $back',
        (tester) async {
      final context = await host(tester);
      final pending = Completer<bool>();
      var cancellations = 0;
      final result = PrismFaceAuth.show(context,
          authenticate: () => pending.future,
          onCancel: () {
            cancellations++;
          },
          labels: const PrismLabels(cancel: 'Stop'));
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

  testWidgets('Provider exceptions fail closed', (tester) async {
    final context = await host(tester);
    final result = PrismFaceAuth.show(context,
        authenticate: () => throw StateError('Unavailable'));
    await advance(tester);
    expect(find.text('Not recognized'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(await result, isFalse);
  });

  testWidgets('Immediate cancellation stops the minimum scan timer',
      (tester) async {
    final context = await host(tester);
    final result = PrismFaceAuth.show(context, authenticate: () async => true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await result, isFalse);
  });

  testWidgets('Reduced motion and translated text fit a small display',
      (tester) async {
    tester.view.physicalSize = const Size(290, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
              disableAnimations: true,
              textScaler: const TextScaler.linear(1.6)),
          child: child!),
      home: const Scaffold(body: Text('Login')),
    ));
    final context = tester.element(find.text('Login'));
    final result = PrismFaceAuth.show(context,
        authenticate: () async => true,
        labels: const PrismLabels(success: 'تم التحقّق بنجاح'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.text('تم التحقّق بنجاح'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(await result, isTrue);
  });
}
