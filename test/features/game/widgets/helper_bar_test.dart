import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/widgets/helper_bar.dart';
import 'package:tint_tangle/features/game/widgets/helper_button.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

import 'game_harness.dart';

HelperButton _helper(WidgetTester tester, String label) => tester
    .widgetList<HelperButton>(find.byType(HelperButton))
    .firstWhere((b) => b.label == label);

void main() {
  testWidgets('shows prices when coins cover them', (tester) async {
    final h = GameHarness();
    addTearDown(h.dispose);
    await h.load();
    await tester.pumpWidget(h.wrap(const HelperBar()));
    await tester.pump();

    expect(find.byType(HelperButton), findsNWidgets(4));
    expect(find.byType(PriceTag), findsNWidgets(2));
    expect(find.byType(AdBadge), findsNothing);
    expect(_helper(tester, 'Undo').count, LevelBloc.maxUndos);
    expect(_helper(tester, 'Hint').price, CoinRules.hintPrice);
    expect(_helper(tester, 'Extra bottle').price, CoinRules.extraBottlePrice);
  });

  testWidgets('short of coins with an ad ready shows ad badges', (
    tester,
  ) async {
    final h = GameHarness(coins: 10);
    addTearDown(h.dispose);
    await h.load();
    await tester.pumpWidget(h.wrap(const HelperBar()));
    await tester.pump();
    expect(find.byType(AdBadge), findsNWidgets(2));

    // The ad goes away: back to (red) prices.
    h.ads
      ..ready = false
      ..announce();
    await tester.pump();
    expect(find.byType(AdBadge), findsNothing);
    expect(_helper(tester, 'Hint').canAfford, isFalse);
  });

  testWidgets('undo is off until a pour; extra bottle reaches the bloc', (
    tester,
  ) async {
    final h = GameHarness();
    addTearDown(h.dispose);
    await h.load();
    await tester.pumpWidget(h.wrap(const HelperBar()));
    await tester.pump();
    expect(_helper(tester, 'Undo').onPressed, isNull);

    await tester.tap(find.bySemanticsLabel(RegExp('^Extra bottle')));
    await tester.pumpAndSettle();
    expect(h.bloc!.state.extraBottlesUsed, 1);
  });
}
