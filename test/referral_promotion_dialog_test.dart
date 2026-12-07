import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tutor_preethi/widgets/referral_promotion_dialog.dart';

void main() {
  test('Reminder is limited to once per week per account', () async {
    SharedPreferences.setMockInitialValues({});
    final now = DateTime.utc(2026, 12, 7);
    expect(await ReferralPromotionFrequency.shouldShow('a', now: now), isTrue);
    await ReferralPromotionFrequency.markShown('a', now: now);
    expect(
      await ReferralPromotionFrequency.shouldShow(
        'a',
        now: now.add(const Duration(days: 6)),
      ),
      isFalse,
    );
    expect(
      await ReferralPromotionFrequency.shouldShow(
        'a',
        now: now.add(const Duration(days: 7)),
      ),
      isTrue,
    );
    expect(await ReferralPromotionFrequency.shouldShow('b', now: now), isTrue);
  });
  for (final accept in [false, true]) {
    testWidgets('Referral popup works on small screens, accept=$accept', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      bool? result;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await showDialog<bool>(
                    context: context,
                    builder: (_) => const ReferralPromotionDialog(),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('500,000'), findsOneWidget);
      final button = find.widgetWithText(
        accept ? FilledButton : TextButton,
        accept ? 'Invite a friend' : 'Maybe later',
      );
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(result, accept);
      expect(tester.takeException(), isNull);
    });
  }
}
