import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutor_preethi/widgets/simulator_demo_section.dart';

void main() {
  test('Demo URL discards existing routes and credentials', () {
    for (final cell in DemoCell.values) {
      final uri = cellDemoUri(
        cell,
        origin: Uri.parse(
          'http://localhost:8766/?game=other&token=secret#/home',
        ),
      );
      expect(
        uri.toString(),
        'http://localhost:8766/simulator-demo/cell-demo/index.html?cell=${cell.name}',
      );
    }
  });
  for (final width in [320.0, 390.0, 1280.0]) {
    testWidgets(
      'Free demo opens both cells at width $width without an account',
      (tester) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final opened = <Uri>[];
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: SimulatorDemoSection(
                  launcher: (uri) async {
                    opened.add(uri);
                    return true;
                  },
                ),
              ),
            ),
          ),
        );
        for (final name in ['animal', 'plant']) {
          await tester.ensureVisible(find.text('Explore $name cell'));
          await tester.tap(find.text('Explore $name cell'));
          await tester.pumpAndSettle();
        }
        expect(opened.map((uri) => uri.queryParameters['cell']), [
          'animal',
          'plant',
        ]);
        expect(
          opened.every(
            (uri) => uri.path == '/simulator-demo/cell-demo/index.html',
          ),
          isTrue,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('Blocked launch shows retry and recovers', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SimulatorDemoSection(
            launcher: (_) async {
              if (++attempts == 1) throw StateError('blocked');
              return true;
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Explore plant cell'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not open the demo'), findsOneWidget);
    await tester.tap(find.text('Explore plant cell'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.textContaining('Could not open the demo'), findsNothing);
  });
}
