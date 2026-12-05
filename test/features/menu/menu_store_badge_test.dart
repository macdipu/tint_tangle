import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/features/store/store_nudge.dart';
import 'package:tint_tangle/services/updates/update_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

import 'menu_harness.dart';

/// The menu's Store button.
RoundIconButton _store(WidgetTester tester) => tester.widget<RoundIconButton>(
  find.byWidgetPredicate((w) => w is RoundIconButton && w.icon == 'icon_coin'),
);

void main() {
  testWidgets('Store badge shows for a new affordable look', (tester) async {
    final h = MenuHarness(coins: 100000)..clearLevels(300);
    await h.pump(tester);
    expect(_store(tester).badge, '!');
  });

  testWidgets('no badge once every affordable look was seen', (tester) async {
    final h = MenuHarness(coins: 100000)..clearLevels(300);
    await h.progress.load();
    await h.economy.load();
    h.tips.seenIds.addAll([
      for (final i in StoreNudge.affordable(
        h.catalog,
        h.ledger.save,
        clearedLevel: 300,
      ))
        '${StoreNudge.seenPrefix}${i.id}',
    ]);
    await h.pump(tester);
    expect(_store(tester).badge, isNull);
  });

  testWidgets('no badge when nothing is affordable', (tester) async {
    final h = MenuHarness(coins: 0);
    await h.pump(tester);
    expect(_store(tester).badge, isNull);
  });

  testWidgets('Settings shows a badge while an update waits', (tester) async {
    final h = MenuHarness();
    await h.pump(tester);
    RoundIconButton settings() => tester.widget<RoundIconButton>(
      find.byWidgetPredicate(
        (w) => w is RoundIconButton && w.icon == 'icon_settings',
      ),
    );
    expect(settings().badge, isNull);
    h.updates.update(const UpdateCheck(available: true));
    await tester.pump();
    expect(settings().badge, '!');
  });
}
