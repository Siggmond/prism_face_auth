import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:prism_example/main.dart';

// The host script sets the simulator's biometric state. The app uses its
// production button, Flutter plugin and LAContext without a mock channel.
void main() {
  final progress = File('${Directory.systemTemp.path}/prism-result.txt');
  void report(String line) {
    progress.writeAsStringSync('$line\n', mode: FileMode.append, flush: true);
    debugPrint(line);
  }

  report('PRISM_START');
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final scenario =
      Platform.environment['PRISM_CASE'] ??
      File(
        '${Directory.systemTemp.path}/prism-case.txt',
      ).readAsStringSync().trim();
  report('PRISM_READY $scenario');
  testWidgets('iPhone Face ID: $scenario', (tester) async {
    await tester.pumpWidget(const NawaDemo());
    report('PRISM_RENDERED $scenario');
    await tester.pumpAndSettle();
    final unlock = find.text('Unlock with Face ID');
    final unlocked = find.text('Lock Nawa');
    expect(unlocked, findsNothing);
    await tester.ensureVisible(unlock);
    await tester.tap(unlock);
    await tester.pump();
    report('PRISM_TAPPED $scenario');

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
      if (target.evaluate().isEmpty) {
        final screen = tester
            .widgetList<Text>(find.byType(Text))
            .map((t) => t.data)
            .join(' ');
        report('PRISM_ERROR $scenario $screen');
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
    report('PRISM_PASS $scenario');
  });
}
