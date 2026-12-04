import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/features/menu/widgets/menu_daily_cards.dart';
import 'package:tint_tangle/features/reminders/reminder_ask.dart';

import '../menu/menu_harness.dart';

const _question = 'Daily reminders?';

// The menu bobs forever, so step frames instead of pumpAndSettle.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

MenuHarness _harness({required int cleared}) => MenuHarness(freshTips: true)
  ..tips.seenIds.add(MenuDailyCards.unlockTip)
  ..clearLevels(cleared)
  ..calendarShownToday();

void main() {
  testWidgets('not asked before level 10', (tester) async {
    final h = _harness(cleared: ReminderAsk.afterLevel - 1);
    await h.pump(tester);
    await _settle(tester);
    expect(find.text(_question), findsNothing);
  });

  testWidgets('asked once after level 10; yes turns reminders on', (
    tester,
  ) async {
    final h = _harness(cleared: ReminderAsk.afterLevel);
    await h.pump(tester);
    await _settle(tester);
    expect(find.text(_question), findsOneWidget);
    expect(h.tips.seen(ReminderAsk.tip), isTrue);

    await tester.tap(find.text('Remind me'));
    await _settle(tester);
    expect(find.text(_question), findsNothing);
    expect(h.reminders.permissionAsked, isTrue);
    expect(h.settings.state.remindersOn, isTrue);
  });

  testWidgets('not now: stays off and the system is not asked', (tester) async {
    final h = _harness(cleared: ReminderAsk.afterLevel);
    await h.pump(tester);
    await _settle(tester);

    await tester.tap(find.text('Not now'));
    await _settle(tester);
    expect(h.reminders.permissionAsked, isFalse);
    expect(h.settings.state.remindersOn, isFalse);
    expect(h.tips.seen(ReminderAsk.tip), isTrue);
  });

  testWidgets('waits while the daily gift pops up', (tester) async {
    final h = MenuHarness(freshTips: true)
      ..tips.seenIds.add(MenuDailyCards.unlockTip)
      ..clearLevels(ReminderAsk.afterLevel);
    await h.pump(tester);
    await _settle(tester);
    expect(find.text(_question), findsNothing);

    // Collecting closes the gift; the question waits for another visit.
    await tester.tap(find.textContaining('Collect'));
    await _settle(tester);
    await _settle(tester);
    expect(find.text(_question), findsNothing);
    expect(h.tips.seen(ReminderAsk.tip), isFalse);
  });
}
