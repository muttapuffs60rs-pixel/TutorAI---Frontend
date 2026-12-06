import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutor_preethi/widgets/home_dashboard.dart';
import 'package:tutor_preethi/widgets/simulator_demo_section.dart';

void main() {
  for (final width in [320.0, 390.0, 1280.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('Home navigation and layout at $width, text $scale', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final calls = <String>[];
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 844),
                textScaler: TextScaler.linear(scale),
              ),
              child: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: HomeDashboard(
                    name: 'Student with a long name',
                    boardName: 'Tamil Nadu State Board',
                    onChangeBoard: () => calls.add('board'),
                    onTuition: () => calls.add('tuition'),
                    onQuizzes: () => calls.add('quizzes'),
                    onSimulations: () => calls.add('simulations'),
                    onHelp: () => calls.add('help'),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(
          tester.getTopLeft(find.text('Simulations')).dy,
          lessThan(tester.getTopLeft(find.byType(SimulatorDemoSection)).dy),
        );
        for (final label in [
          'Change',
          'Tuition',
          'Quizzes',
          'Simulations',
          'How to use Arivora',
        ]) {
          await tester.ensureVisible(find.text(label));
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
        }
        expect(calls, ['board', 'tuition', 'quizzes', 'simulations', 'help']);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
