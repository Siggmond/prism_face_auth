import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_example/main.dart';

void main() {
  testWidgets('A rejected Face ID check never starts the welcome transition', (
    tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.siggmond/prism_face_id'),
          (call) async => 'rejected',
        );
    await tester.pumpWidget(const NawaDemo());
    await tester.tap(find.text('Unlock with Face ID'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2200));
    expect(find.text('Processing'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 420));
    expect(find.text('Not recognized'), findsOneWidget);
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Unlocked'), findsNothing);
      expect(find.text('Lock Nawa'), findsNothing);
    }
    await tester.pumpAndSettle();
    expect(find.text('Unlock with Face ID'), findsOneWidget);
  });

  for (final status in [
    'unsupported',
    'notEnrolled',
    'cancelled',
    'lockedOut',
    'rejected',
    'unavailable',
    'configuration',
    'unknown',
    'verified',
  ]) {
    testWidgets('Nawa with native result $status', (tester) async {
      var attempts = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('dev.siggmond/prism_face_id'),
            (call) async {
              expect(call.method, 'verify');
              expect(call.arguments['reason'], 'Unlock Nawa with Face ID');
              attempts++;
              return status;
            },
          );
      await tester.pumpWidget(const NawaDemo());
      expect(find.text('Demo login'), findsNothing);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.byType(Switch), findsNothing);
      await tester.tap(find.text('Unlock with Face ID'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(attempts, 1);
      expect(
        find.text('Lock Nawa'),
        status == 'verified' ? findsOneWidget : findsNothing,
      );
      if (status == 'verified') {
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();
        expect(find.text('Lock Nawa'), findsNothing);
      }
    });
  }
}
