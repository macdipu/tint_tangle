import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/ui_kit/rewards/coin_counter.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_kind.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_target.dart';
import 'package:tint_tangle/ui_kit/rewards/star_counter.dart';

import 'rewards_harness.dart';

String shownNumber(WidgetTester tester) {
  final text = tester.widget<Text>(
    find.descendant(of: find.byType(CoinCounter), matching: find.byType(Text)),
  );
  return text.data!;
}

void main() {
  testWidgets('counts up to the new value and announces only the final', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      rewardsHarness(child: const CoinCounter(value: 10)),
    );
    expect(shownNumber(tester), '10');

    await tester.pumpWidget(
      rewardsHarness(child: const CoinCounter(value: 50)),
    );
    await tester.pump(const Duration(milliseconds: 120));
    final mid = int.parse(shownNumber(tester));
    expect(mid, inExclusiveRange(10, 50));
    // Semantics already carry the final balance, not the in-between number.
    expect(
      tester.getSemantics(find.bySemanticsLabel('Coins')),
      matchesSemantics(label: 'Coins', value: '50', isLiveRegion: true),
    );

    await tester.pumpAndSettle();
    expect(shownNumber(tester), '50');
    semantics.dispose();
  });

  testWidgets('pulses when the value goes up', (tester) async {
    await tester.pumpWidget(rewardsHarness(child: const CoinCounter(value: 1)));
    await tester.pumpWidget(rewardsHarness(child: const CoinCounter(value: 2)));
    await tester.pump(const Duration(milliseconds: 140));
    final scale = tester.widget<Transform>(
      find
          .descendant(
            of: find.byType(CoinCounter),
            matching: find.byType(Transform),
          )
          .first,
    );
    expect(scale.transform.getMaxScaleOnAxis(), greaterThan(1.05));
    await tester.pumpAndSettle();
  });

  testWidgets('reduced motion jumps straight to the value', (tester) async {
    await tester.pumpWidget(
      rewardsHarness(reduced: true, child: const CoinCounter(value: 10)),
    );
    await tester.pumpWidget(
      rewardsHarness(reduced: true, child: const CoinCounter(value: 99)),
    );
    expect(shownNumber(tester), '99');
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('held amount stays off until released', (tester) async {
    final target = RewardTarget(RewardKind.coin);
    addTearDown(target.dispose);
    await tester.pumpWidget(
      rewardsHarness(child: CoinCounter(value: 10, target: target)),
    );
    target.hold(40);
    await tester.pumpWidget(
      rewardsHarness(child: CoinCounter(value: 50, target: target)),
    );
    await tester.pumpAndSettle();
    expect(shownNumber(tester), '10');

    target.release(25);
    await tester.pumpAndSettle();
    expect(shownNumber(tester), '35');

    target.release(15);
    await tester.pumpAndSettle();
    expect(shownNumber(tester), '50');
  });

  testWidgets('a hold before the balance updates never dips the number', (
    tester,
  ) async {
    final target = RewardTarget(RewardKind.coin);
    addTearDown(target.dispose);
    await tester.pumpWidget(
      rewardsHarness(child: CoinCounter(value: 10, target: target)),
    );
    target.hold(40);
    await tester.pumpAndSettle();
    expect(shownNumber(tester), '10');
  });

  testWidgets('registers as the active target while mounted', (tester) async {
    await tester.pumpWidget(rewardsHarness(child: const CoinCounter(value: 3)));
    final active = RewardTarget.active(RewardKind.coin);
    expect(active, isNotNull);
    expect(active!.globalRect, isNotNull);
    expect(RewardTarget.active(RewardKind.star), isNull);

    await tester.pumpWidget(rewardsHarness(child: const SizedBox()));
    expect(RewardTarget.active(RewardKind.coin), isNull);
    expect(active.isDisposed, isTrue);
  });

  testWidgets('StarCounter announces stars', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(rewardsHarness(child: const StarCounter(value: 7)));
    expect(
      tester.getSemantics(find.bySemanticsLabel('Stars')),
      matchesSemantics(label: 'Stars', value: '7', isLiveRegion: true),
    );
    expect(RewardTarget.active(RewardKind.star), isNotNull);
    semantics.dispose();
  });
}
