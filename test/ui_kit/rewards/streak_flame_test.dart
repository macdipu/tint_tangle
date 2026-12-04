import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/ui_kit/rewards/streak_flame.dart';

import 'rewards_harness.dart';

void main() {
  testWidgets('announces the day count', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(rewardsHarness(child: const StreakFlame(days: 4)));
    expect(
      tester.getSemantics(find.bySemanticsLabel('Day streak')),
      matchesSemantics(label: 'Day streak', value: '4'),
    );
    expect(find.text('4'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a lit flame flickers', (tester) async {
    await tester.pumpWidget(rewardsHarness(child: const StreakFlame(days: 4)));
    Matrix4 transform() => tester
        .widget<Transform>(
          find.descendant(
            of: find.byType(StreakFlame),
            matching: find.byType(Transform),
          ),
        )
        .transform;
    final before = transform().clone();
    await tester.pump(const Duration(milliseconds: 300));
    expect(transform(), isNot(before));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('reduced motion and a zero streak hold still', (tester) async {
    await tester.pumpWidget(
      rewardsHarness(reduced: true, child: const StreakFlame(days: 4)),
    );
    expect(tester.binding.hasScheduledFrame, isFalse);

    await tester.pumpWidget(rewardsHarness(child: const StreakFlame(days: 0)));
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(find.byType(Opacity), findsOneWidget);
  });
}
