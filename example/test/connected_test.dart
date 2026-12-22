import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_example/main.dart';

void main() {
  testWidgets(
    'Connected Nawa only opens after the supplied verifier succeeds',
    (tester) async {
      int attempts = 0;
      await tester.pumpWidget(
        NawaDemo.connected(authenticate: () async => ++attempts == 2),
      );
      expect(find.text('Demo login'), findsNothing);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('Simulate a failed scan'), findsNothing);
      for (int i = 1; i <= 2; i++) {
        await tester.tap(find.text('Unlock Nawa'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(attempts, i);
        expect(find.text('Log out'), i == 1 ? findsNothing : findsOneWidget);
      }
    },
  );
}
