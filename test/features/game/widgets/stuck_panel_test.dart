import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/features/game/widgets/stuck_panel.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

import 'game_harness.dart';

void main() {
  late GameHarness h;
  late List<String> calls;

  setUp(() {
    h = GameHarness();
    calls = [];
  });

  tearDown(() => h.dispose());

  StuckPanel panel({
    bool canUndo = true,
    bool canAddBottle = true,
    int coins = 500,
    bool adReady = true,
  }) => StuckPanel(
    canUndo: canUndo,
    canAddBottle: canAddBottle,
    coins: coins,
    adReady: adReady,
    onUndo: () => calls.add('undo'),
    onAddBottle: () => calls.add('bottle'),
    onRestart: () => calls.add('restart'),
  );

  GameButton button(WidgetTester tester, String label) =>
      tester.widget<GameButton>(find.widgetWithText(GameButton, label));

  testWidgets('offers Undo, +1 Bottle with its price and Restart', (
    tester,
  ) async {
    await tester.pumpWidget(h.wrap(panel()));
    expect(find.widgetWithText(Ribbon, 'Out of moves?'), findsOneWidget);
    expect(button(tester, '+1 Bottle').price, CoinRules.extraBottlePrice);
    expect(button(tester, '+1 Bottle').adBadge, isFalse);

    for (final label in ['Undo', '+1 Bottle', 'Restart']) {
      await tester.tap(find.widgetWithText(GameButton, label));
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(calls, ['undo', 'bottle', 'restart']);
  });

  testWidgets('short of coins with an ad ready shows the ad badge', (
    tester,
  ) async {
    await tester.pumpWidget(h.wrap(panel(coins: 10)));
    expect(button(tester, '+1 Bottle').adBadge, isTrue);
    expect(button(tester, '+1 Bottle').price, isNull);
  });

  testWidgets('short of coins without an ad shows a red price', (tester) async {
    await tester.pumpWidget(h.wrap(panel(coins: 10, adReady: false)));
    expect(button(tester, '+1 Bottle').price, CoinRules.extraBottlePrice);
    expect(button(tester, '+1 Bottle').canAfford, isFalse);
  });

  testWidgets('used-up helpers are disabled', (tester) async {
    await tester.pumpWidget(h.wrap(panel(canUndo: false, canAddBottle: false)));
    expect(button(tester, 'Undo').onPressed, isNull);
    expect(button(tester, '+1 Bottle').onPressed, isNull);
    expect(button(tester, 'Restart').onPressed, isNotNull);
  });

  testWidgets('circling variant: softer text and a Keep trying close', (
    tester,
  ) async {
    await tester.pumpWidget(
      h.wrap(
        StuckPanel.circling(
          canUndo: true,
          canAddBottle: true,
          coins: 500,
          adReady: true,
          onUndo: () => calls.add('undo'),
          onAddBottle: () => calls.add('bottle'),
          onRestart: () => calls.add('restart'),
          onClose: () => calls.add('close'),
        ),
      ),
    );
    expect(find.widgetWithText(Ribbon, 'Going in circles?'), findsOneWidget);
    expect(find.text('Same spots again. Try another way:'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Keep trying'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(calls, ['close']);
  });

  testWidgets('out-of-moves panel has no close button', (tester) async {
    await tester.pumpWidget(h.wrap(panel()));
    expect(find.bySemanticsLabel('Keep trying'), findsNothing);
  });
}
