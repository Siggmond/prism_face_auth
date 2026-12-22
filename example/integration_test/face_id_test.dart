import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:prism_example/main.dart';

// The host script sets the simulator's biometric state. The app uses its
// production button, Flutter plugin and LAContext without a mock channel.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final scenario = Platform.environment['PRISM_CASE']!;
  testWidgets('iPhone Face ID: $scenario', (tester) async {
    await tester.pumpWidget(const NawaDemo());
    await tester.pumpAndSettle();
    final unlock = find.text('Unlock with Face ID');
    final unlocked = find.text('Lock Nawa');
    expect(unlocked, findsNothing);
    await tester.ensureVisible(unlock);
    await tester.tap(unlock);
    await tester.pump();
    debugPrint('PRISM_TAPPED $scenario');

    if (scenario == 'nonmatch') {
      // iOS can keep its sheet open for a retry after an incorrect face.
      for (var i = 0; i < 70; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(unlocked, findsNothing);
      }
    } else {
      final target = scenario == 'match'
          ? unlocked
          : find.text('Set up Face ID in iPhone Settings, then try again.');
      for (var i = 0; i < 220 && target.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(target, findsOneWidget);
      if (scenario == 'match') {
        await tester.pumpAndSettle();
        await tester.tap(unlocked);
        await tester.pumpAndSettle();
        expect(unlock, findsOneWidget);
      }
      expect(unlocked, findsNothing);
    }
    debugPrint('PRISM_PASS $scenario');
  });
}
