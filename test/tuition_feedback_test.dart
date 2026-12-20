import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutor_preethi/widgets/tuition_feedback.dart';

void main() {
  for (final mode in [
    'skip',
    'rating only',
    'retry with comment',
    'too early',
  ]) {
    testWidgets(mode, (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final saves = <(int?, String?)>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => TextButton(
                onPressed: () => offerTuitionFeedback(
                  ctx,
                  eligible: () async => mode != 'too early',
                  save: (r, c) async {
                    saves.add((r, c));
                    if (mode == 'retry with comment' && saves.length == 1)
                      throw Exception();
                  },
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      if (mode == 'too early') {
        expect(find.byType(Dialog), findsNothing);
        expect(saves, isEmpty);
        return;
      }
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      Future<void> click(String label) async {
        await tester.ensureVisible(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      if (mode == 'skip') {
        await click('Skip');
        expect(saves, [(null, null)]);
        return;
      }
      await tester.tap(find.byTooltip('4 out of 5 stars'));
      await tester.pumpAndSettle();
      if (mode == 'retry with comment') {
        await tester.enterText(find.byType(TextField), '  More examples  ');
        await click('Send feedback');
        expect(
          find.text('Couldn’t send feedback. Please try again.'),
          findsOneWidget,
        );
      }
      await click('Send feedback');
      expect(saves.last, (4, mode == 'rating only' ? null : 'More examples'));
      expect(find.byType(Dialog), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
