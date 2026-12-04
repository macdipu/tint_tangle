import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/features/game/widgets/game_hud.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

import 'game_harness.dart';

void main() {
  late GameHarness h;
  late RewardTarget target;

  setUp(() {
    h = GameHarness(coins: 320);
    target = RewardTarget(RewardKind.coin);
  });

  tearDown(() async {
    target.dispose();
    await h.dispose();
  });

  testWidgets('shows the level ribbon, moves and the coin counter', (
    tester,
  ) async {
    await h.load();
    await tester.pumpWidget(
      h.wrap(GameHud(coinTarget: target, onPause: () {})),
    );
    await tester.pumpAndSettle();

    expect(find.widgetWithText(Ribbon, 'Level 7'), findsOneWidget);
    expect(find.text('Moves 0  ·  Par 5'), findsOneWidget);
    expect(find.byType(CoinCounter), findsOneWidget);
    expect(find.text('320'), findsOneWidget);
    // The counter is the target won coins fly into.
    expect(target.globalRect, isNotNull);
  });

  testWidgets('Daily Challenge shows a Daily ribbon', (tester) async {
    await tester.pumpWidget(
      h.wrap(
        GameHud(coinTarget: target, onPause: () {}),
        level: puzzle(number: 0),
      ),
    );
    expect(find.widgetWithText(Ribbon, 'Daily'), findsOneWidget);
  });

  testWidgets('pause button answers the tap and calls back once', (
    tester,
  ) async {
    var pauses = 0;
    await tester.pumpWidget(
      h.wrap(GameHud(coinTarget: target, onPause: () => pauses++)),
    );
    await tester.tap(find.bySemanticsLabel('Pause'));
    await tester.pumpAndSettle();
    expect(pauses, 1);
    expect(h.haptics.lightCount, 1);
  });
}
