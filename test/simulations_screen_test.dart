import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutor_preethi/screens/simulations_screen.dart';

void main() {
  for (final width in [320.0, 390.0, 1280.0]) {
    testWidgets('Simulation entry fits width $width and opens trusted engine', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Uri? destination;
      await tester.pumpWidget(
        MaterialApp(
          home: SimulationsScreen(
            accessLoader: () async => Uri.parse(
              'https://akka-tutor-backend.onrender.com/simulations/start#test-ticket',
            ),
            launcher: (uri) async {
              destination = uri;
              return true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Open simulations'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open simulations'));
      await tester.pumpAndSettle();
      expect(
        destination.toString(),
        'https://akka-tutor-backend.onrender.com/simulations/start#test-ticket',
      );
      expect(destination!.query, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('Launch failure is visible and retry succeeds', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: SimulationsScreen(
          accessLoader: () async => Uri.parse(
            'https://akka-tutor-backend.onrender.com/simulations/start#test-ticket',
          ),
          launcher: (_) async {
            if (++attempts == 1) throw Exception('blocked');
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open simulations'));
    await tester.pumpAndSettle();
    expect(
      find.text('Could not open simulations. Please try again.'),
      findsOneWidget,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open simulations'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(
      find.text('Could not open simulations. Please try again.'),
      findsNothing,
    );
  });
}
