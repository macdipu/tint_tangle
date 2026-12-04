import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/features/game/widgets/milestone_tube.dart';
import 'package:tint_tangle/features/game/widgets/win_panel.dart';
import 'package:tint_tangle/features/game/widgets/win_stars.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

import 'game_harness.dart';

/// Win panel above a HUD-style coin counter that shares [target].
Widget _scene({
  required RewardTarget target,
  required int coins,
  required ValueListenable<int> reward,
  required ValueListenable<bool> doubled,
  int level = 7,
  int stars = 3,
  VoidCallback? onStar,
  VoidCallback? onNext,
  GamePressCallback? onDouble,
  bool panel = true,
  bool milestone = true,
}) => Column(
  children: [
    CoinCounter(value: coins, target: target),
    Expanded(
      child: Center(
        child: SingleChildScrollView(
          child: !panel
              ? null
              : WinPanel(
                  levelNumber: level,
                  stars: stars,
                  reward: reward,
                  doubled: doubled,
                  coinTarget: target,
                  onDouble: onDouble ?? () {},
                  onNext: onNext ?? () {},
                  onStarStamp: onStar,
                  showMilestone: milestone,
                ),
        ),
      ),
    ),
  ],
);

String _counter(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(
        of: find.byType(CoinCounter),
        matching: find.byType(Text),
      ),
    )
    .data!;

void main() {
  late GameHarness h;
  late RewardTarget target;
  late ValueNotifier<int> reward;
  late ValueNotifier<bool> doubled;

  setUp(() {
    h = GameHarness();
    target = RewardTarget(RewardKind.coin);
    reward = ValueNotifier(0);
    doubled = ValueNotifier(false);
  });

  tearDown(() async {
    target.dispose();
    reward.dispose();
    doubled.dispose();
    await h.dispose();
  });

  testWidgets('stars stamp one by one, then coins fly into the counter', (
    tester,
  ) async {
    var stamps = 0;
    await tester.pumpWidget(
      h.wrap(
        _scene(
          target: target,
          coins: 100,
          reward: reward,
          doubled: doubled,
          panel: false,
        ),
      ),
    );
    // As the page does: hold the reward, then grant it.
    target.hold(25);
    reward.value = 25;
    await tester.pumpWidget(
      h.wrap(
        _scene(
          target: target,
          coins: 125,
          reward: reward,
          doubled: doubled,
          onStar: () => stamps++,
        ),
      ),
    );
    expect(find.widgetWithText(Ribbon, 'Level complete!'), findsOneWidget);
    expect(find.text('+25'), findsOneWidget);
    expect(_counter(tester), '100', reason: 'held until the coins land');

    await tester.pump(WinStars.startDelay + WinStars.stampLength);
    expect(stamps, 1);
    await tester.pump(WinStars.stampGap * 2);
    expect(stamps, 3);

    // Stars done: the burst flies and lands.
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(h.rewardAudio.played, isNotEmpty);
    expect(target.pending, 0);
    expect(_counter(tester), '125');
  });

  testWidgets('reduced motion: one star sound and coins at once', (
    tester,
  ) async {
    var stamps = 0;
    target.hold(25);
    reward.value = 25;
    await tester.pumpWidget(
      h.wrap(
        _scene(
          target: target,
          coins: 125,
          reward: reward,
          doubled: doubled,
          stars: 2,
          onStar: () => stamps++,
        ),
        reduceMotion: true,
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(stamps, 1);
    expect(target.pending, 0);
    expect(_counter(tester), '125');
  });

  testWidgets('leaving before the flight still shows the coins', (
    tester,
  ) async {
    target.hold(25);
    reward.value = 25;
    await tester.pumpWidget(
      h.wrap(
        _scene(target: target, coins: 125, reward: reward, doubled: doubled),
      ),
    );
    await tester.pumpWidget(h.wrap(const SizedBox()));
    await tester.pump();
    expect(target.pending, 0);
  });

  testWidgets('x2 coins shows while an ad is ready and calls back', (
    tester,
  ) async {
    var doubles = 0;
    reward.value = 25;
    await tester.pumpWidget(
      h.wrap(
        _scene(
          target: target,
          coins: 125,
          reward: reward,
          doubled: doubled,
          onDouble: () => doubles++,
        ),
      ),
    );
    await tester.pump();
    final x2 = find.widgetWithText(GameButton, 'x2 coins');
    expect(x2, findsOneWidget);
    expect(tester.widget<GameButton>(x2).adBadge, isTrue);
    await tester.tap(x2);
    await tester.pump(const Duration(milliseconds: 200));
    expect(doubles, 1);

    doubled.value = true;
    await tester.pump();
    expect(x2, findsNothing);
  });

  testWidgets('no x2 when nothing was won', (tester) async {
    await tester.pumpWidget(
      h.wrap(
        _scene(target: target, coins: 0, reward: reward, doubled: doubled),
      ),
    );
    await tester.pump();
    expect(find.widgetWithText(GameButton, 'x2 coins'), findsNothing);
  });

  testWidgets('Next calls back; milestone tube shows the block', (
    tester,
  ) async {
    var nexts = 0;
    await tester.pumpWidget(
      h.wrap(
        _scene(
          target: target,
          coins: 0,
          reward: reward,
          doubled: doubled,
          level: 13,
          onNext: () => nexts++,
        ),
      ),
    );
    await tester.pump();
    expect(find.text('7 more to level 20'), findsOneWidget);
    await tester.tap(find.widgetWithText(GameButton, 'Next'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(nexts, 1);
  });

  testWidgets('replay of a cleared level: no milestone tube', (tester) async {
    await tester.pumpWidget(
      h.wrap(
        _scene(
          target: target,
          coins: 0,
          reward: reward,
          doubled: doubled,
          milestone: false,
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(MilestoneTube), findsNothing);
    expect(find.widgetWithText(GameButton, 'Next'), findsOneWidget);
  });

  testWidgets('Daily: Done, no milestone tube', (tester) async {
    await tester.pumpWidget(
      h.wrap(
        _scene(
          target: target,
          coins: 0,
          reward: reward,
          doubled: doubled,
          level: 0,
        ),
      ),
    );
    await tester.pump();
    expect(find.widgetWithText(Ribbon, 'Daily complete!'), findsOneWidget);
    expect(find.widgetWithText(GameButton, 'Done'), findsOneWidget);
    expect(find.byType(MilestoneTube), findsNothing);
  });

  test('milestone blocks', () {
    expect(MilestoneTube.doneInBlock(1), 1);
    expect(MilestoneTube.doneInBlock(10), 10);
    expect(MilestoneTube.doneInBlock(11), 1);
    expect(MilestoneTube.blockEnd(1), 10);
    expect(MilestoneTube.blockEnd(10), 10);
    expect(MilestoneTube.blockEnd(11), 20);
  });
}
