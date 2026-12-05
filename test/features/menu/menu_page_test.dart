import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/data/repositories/daily_repository.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/features/daily/widgets/daily_reward_popup.dart';
import 'package:tint_tangle/features/menu/widgets/daily_icon_card.dart';
import 'package:tint_tangle/features/menu/widgets/menu_bob.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

import 'menu_harness.dart';

// Bobbing and glowing loop forever, so pumpAndSettle never returns: step
// frames for two seconds instead (route transitions, coin flights).
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

String _counterText<T extends Widget>(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(of: find.byType(T), matching: find.byType(Text)),
    )
    .data!;

void main() {
  testWidgets('new player: Play opens level 1, no daily cards yet', (
    tester,
  ) async {
    final h = MenuHarness();
    await h.pump(tester);

    expect(find.text('Tint Tangle'), findsOneWidget);
    expect(find.text('Level 1'), findsOneWidget);
    expect(find.byType(DailyIconCard), findsNothing);
    expect(_counterText<CoinCounter>(tester), '100');
    expect(_counterText<StarCounter>(tester), '0');

    await tester.tap(find.text('Play'));
    await _settle(tester);
    expect(find.text('route /play/1'), findsOneWidget);
    expect(h.haptics.lightCount, 1);
  });

  testWidgets('Play opens the next level and stars add up', (tester) async {
    final h = MenuHarness()..clearLevels(3, stars: 2);
    await h.pump(tester);

    expect(find.text('Level 4'), findsOneWidget);
    expect(_counterText<StarCounter>(tester), '6');
    await tester.tap(find.text('Play'));
    await _settle(tester);
    expect(find.text('route /play/4'), findsOneWidget);
  });

  for (final (label, route) in [
    ('Store', '/shop'),
    ('Levels', '/levels'),
    ('Settings', '/settings'),
  ]) {
    testWidgets('$label button opens $route', (tester) async {
      await MenuHarness().pump(tester);
      await tester.tap(find.bySemanticsLabel(label));
      await _settle(tester);
      expect(find.text('route $route'), findsOneWidget);
    });
  }

  testWidgets('stars in the top bar open /profile', (tester) async {
    await MenuHarness().pump(tester);
    await tester.tap(find.bySemanticsLabel(RegExp(r'^Profile, \d+ stars$')));
    await _settle(tester);
    expect(find.text('route /profile'), findsOneWidget);
  });

  testWidgets('daily gift: the card opens the calendar, collect pays', (
    tester,
  ) async {
    final h = MenuHarness()
      ..clearLevels(DailyRules.calendarUnlockLevel)
      ..calendarShownToday();
    await h.pump(tester);

    expect(find.text('Daily gift'), findsOneWidget);
    expect(find.text('Challenge'), findsNothing);
    expect(find.text('+20'), findsOneWidget);
    expect(find.byType(DailyRewardPopup), findsNothing);

    await tester.tap(find.text('Daily gift'));
    await _settle(tester);
    expect(find.byType(DailyRewardPopup), findsOneWidget);
    expect(h.economy.state, 100);

    await tester.tap(find.text('Collect +20'));
    await _settle(tester);
    await _settle(tester);

    expect(find.byType(DailyRewardPopup), findsNothing);

    expect(h.economy.state, 120);
    expect(h.dailyRepo.saved.claimCount, 1);
    expect(_counterText<CoinCounter>(tester), '120');
    // 18:30 -> midnight.
    expect(find.text('5h 30m'), findsOneWidget);
    // The missions card sits under the daily ones; the gift is first.
    final card = tester.widget<DailyIconCard>(find.byType(DailyIconCard).first);
    expect(card.onPressed, isNull);
    expect(card.glowing, isFalse);
  });

  testWidgets('daily gift lights up again when the day turns', (tester) async {
    final h = MenuHarness(now: DateTime(2026, 12, 4, 23, 59, 50))
      ..clearLevels(DailyRules.calendarUnlockLevel);
    h.dailyRepo.saved = const DailySave(lastClaimKey: 20261204, claimCount: 1);
    await h.pump(tester);
    expect(find.text('1m'), findsOneWidget);
    expect(find.byType(DailyRewardPopup), findsNothing);

    h.now = DateTime(2026, 12, 5, 0, 0, 20);
    await tester.pump(const Duration(seconds: 30));
    await tester.pump();

    final card = find.byType(DailyIconCard).first;
    expect(
      find.descendant(of: card, matching: find.text('+30')),
      findsOneWidget,
    );
    expect(tester.widget<DailyIconCard>(card).glowing, isTrue);
    // The new day's stamp pops the calendar up by itself.
    await _settle(tester);
    expect(find.text('Collect +30'), findsOneWidget);
  });

  testWidgets('daily challenge card opens the challenge when ready', (
    tester,
  ) async {
    final h = MenuHarness()
      ..clearLevels(DailyRules.challengeUnlockLevel)
      ..calendarShownToday();
    await h.pump(tester);

    expect(find.text('Daily gift'), findsOneWidget);
    expect(find.text('+${DailyRules.challengeReward}'), findsOneWidget);
    await tester.tap(find.text('Challenge'));
    await _settle(tester);
    expect(find.text('route /daily'), findsOneWidget);
  });

  testWidgets('a done challenge greys out, counts down, shows the streak', (
    tester,
  ) async {
    final h = MenuHarness()..clearLevels(DailyRules.challengeUnlockLevel);
    h.dailyRepo.saved = const DailySave(
      lastChallengeKey: 20261204,
      challengeStreak: 4,
    );
    h.calendarShownToday();
    await h.pump(tester);

    final challenge = tester.widget<DailyIconCard>(
      find.widgetWithText(DailyIconCard, 'Challenge'),
    );
    expect(challenge.onPressed, isNull);
    expect(challenge.status, '5h 30m');
    // In the top bar and on the challenge card.
    final flames = tester.widgetList<StreakFlame>(find.byType(StreakFlame));
    expect(flames.map((f) => f.days), [4, 4]);

    await tester.tap(find.text('Challenge'), warnIfMissed: false);
    await _settle(tester);
    expect(find.text('route /daily'), findsNothing);
  });

  testWidgets('reduced motion: the Play button holds still', (tester) async {
    final h = MenuHarness()
      ..clearLevels(DailyRules.challengeUnlockLevel)
      ..calendarShownToday();
    await h.pump(tester, reduceMotion: true);
    await tester.pumpAndSettle();

    final shift = tester.widget<Transform>(
      find
          .descendant(
            of: find.byType(MenuBob),
            matching: find.byType(Transform),
          )
          .first,
    );
    expect(shift.transform.getTranslation().y, 0);
  });
}
