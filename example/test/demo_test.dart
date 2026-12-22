import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_example/main.dart';
import 'package:prism_face_auth/prism_face_auth.dart';

void main() {
  testWidgets('Demo renders the mesh, unlocks and logs out', (tester) async {
    final oldShadows = debugDisableShadows;
    try {
      debugDisableShadows = false;
      const record = bool.fromEnvironment('RECORD');
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(() async {
        await (FontLoader('Inter')..addFont(rootBundle.load('fonts/Inter.ttf')))
            .load();
        await (FontLoader('MaterialIcons')
              ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
            .load();
      });
      final key = GlobalKey();
      await tester
          .pumpWidget(RepaintBoundary(key: key, child: const NawaDemo()));
      await tester.pumpAndSettle();
      Future<void> capture(int index) async {
        if (!record) return;
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final img = await boundary.toImage();
          final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
          final file = File('frames/${index.toString().padLeft(3, "0")}.png');
          file.parent.createSync(recursive: true);
          file.writeAsBytesSync(bytes!.buffer.asUint8List());
          img.dispose();
        });
      }

      await capture(0);
      await tester.tap(find.text('Preview face animation'));
      await tester.pump();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 180));
      });
      await tester.pump();
      for (int i = 1; i <= 116; i++) {
        await tester.pump(const Duration(milliseconds: 66));
        if (i == 27) {
          expect(find.text('Scanning'), findsOneWidget);
          final mesh = tester.widget<FutureBuilder<dynamic>>(find.descendant(
              of: find.byType(PrismFaceIndicator),
              matching: find.byWidgetPredicate((w) => w is FutureBuilder)));
          expect(
              await tester.runAsync(() async => await mesh.future), isNotNull);
        }
        if (i == 69) expect(find.text('Unlocked'), findsOneWidget);
        await capture(i);
      }
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Preview face animation'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Not recognized'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
    } finally {
      debugDisableShadows = oldShadows;
    }
  });
}
