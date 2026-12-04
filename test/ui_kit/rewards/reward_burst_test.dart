import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/ui_kit/rewards/coin_counter.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_burst.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_kind.dart';
import 'package:tint_tangle/ui_kit/rewards/star_counter.dart';

import 'rewards_harness.dart';

const _source = Rect.fromLTWH(150, 600, 100, 60);

/// A coin counter at the top and a launch point for bursts.
Widget _scene({
  required int coins,
  required GlobalKey launcher,
  required NoopAudioService audio,
  bool showCounter = true,
  bool reduced = false,
}) => rewardsHarness(
  audio: audio,
  reduced: reduced,
  child: SizedBox(
    width: 400,
    height: 800,
    child: Column(
      children: [
        if (showCounter) CoinCounter(value: coins) else const SizedBox(),
        const Spacer(),
        SizedBox(key: launcher, width: 10, height: 10),
      ],
    ),
  ),
);

String _coinsShown(WidgetTester tester) => tester
    .widget<Text>(
      find.descendant(
        of: find.byType(CoinCounter),
        matching: find.byType(Text),
      ),
    )
    .data!;

void main() {
  late NoopAudioService audio;
  late GlobalKey launcher;

  setUp(() {
    audio = NoopAudioService();
    launcher = GlobalKey();
  });

  testWidgets('flies, counts up as coins land and completes once', (
    tester,
  ) async {
    await tester.pumpWidget(
      _scene(coins: 100, launcher: launcher, audio: audio),
    );
    var completed = 0;
    final done = RewardBurst.show(
      launcher.currentContext!,
      kind: RewardKind.coin,
      amount: 20,
      from: _source,
      onComplete: () => completed++,
    );
    // The reward is granted right away; the counter holds it back.
    await tester.pumpWidget(
      _scene(coins: 120, launcher: launcher, audio: audio),
    );
    await tester.pump();
    expect(find.byType(RewardBurst), findsOneWidget);
    expect(_coinsShown(tester), '100');

    // Part way: some coins landed, so the number moved but is not done.
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(const Duration(milliseconds: 300));
    final mid = int.parse(_coinsShown(tester));
    expect(mid, inExclusiveRange(100, 120));

    await tester.pumpAndSettle();
    expect(_coinsShown(tester), '120');
    expect(find.byType(RewardBurst), findsNothing);
    expect(completed, 1);
    await expectLater(done, completes);
  });

  testWidgets('one sound per coin, capped at six', (tester) async {
    await tester.pumpWidget(_scene(coins: 0, launcher: launcher, audio: audio));
    unawaited(
      RewardBurst.show(
        launcher.currentContext!,
        kind: RewardKind.coin,
        amount: 50,
        from: _source,
      ),
    );
    await tester.pumpAndSettle();
    expect(audio.played, List.filled(6, Sfx.coin));

    audio.played.clear();
    unawaited(
      RewardBurst.show(
        launcher.currentContext!,
        kind: RewardKind.coin,
        amount: 3,
        from: _source,
      ),
    );
    await tester.pumpAndSettle();
    expect(audio.played, List.filled(3, Sfx.coin));
  });

  testWidgets('stars fly to the star counter with the star sound', (
    tester,
  ) async {
    await tester.pumpWidget(
      rewardsHarness(
        audio: audio,
        child: Column(
          children: [
            const StarCounter(value: 5),
            SizedBox(key: launcher, width: 10, height: 10),
          ],
        ),
      ),
    );
    var completed = 0;
    unawaited(
      RewardBurst.show(
        launcher.currentContext!,
        kind: RewardKind.star,
        amount: 3,
        from: _source,
        onComplete: () => completed++,
      ),
    );
    await tester.pumpAndSettle();
    expect(audio.played, List.filled(3, Sfx.star));
    expect(completed, 1);
  });

  testWidgets('counter page closing mid-flight breaks nothing', (tester) async {
    await tester.pumpWidget(_scene(coins: 0, launcher: launcher, audio: audio));
    var completed = 0;
    unawaited(
      RewardBurst.show(
        launcher.currentContext!,
        kind: RewardKind.coin,
        amount: 10,
        from: _source,
        onComplete: () => completed++,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(
      _scene(coins: 10, launcher: launcher, audio: audio, showCounter: false),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(RewardBurst), findsNothing);
    expect(completed, 1);
  });

  testWidgets('whole overlay torn down mid-flight still completes once', (
    tester,
  ) async {
    await tester.pumpWidget(_scene(coins: 0, launcher: launcher, audio: audio));
    var completed = 0;
    final done = RewardBurst.show(
      launcher.currentContext!,
      kind: RewardKind.coin,
      amount: 10,
      from: _source,
      onComplete: () => completed++,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(completed, 1);
    await expectLater(done, completes);
  });

  testWidgets('reduced motion: no flight, one sound, counter just updates', (
    tester,
  ) async {
    await tester.pumpWidget(
      _scene(coins: 10, launcher: launcher, audio: audio, reduced: true),
    );
    var completed = 0;
    unawaited(
      RewardBurst.show(
        launcher.currentContext!,
        kind: RewardKind.coin,
        amount: 30,
        from: _source,
        onComplete: () => completed++,
      ),
    );
    await tester.pumpWidget(
      _scene(coins: 40, launcher: launcher, audio: audio, reduced: true),
    );
    expect(find.byType(RewardBurst), findsNothing);
    expect(_coinsShown(tester), '40');
    expect(audio.played, [Sfx.coin]);
    expect(completed, 1);
  });

  testWidgets('no counter on screen: completes without flying', (tester) async {
    await tester.pumpWidget(
      _scene(coins: 0, launcher: launcher, audio: audio, showCounter: false),
    );
    var completed = 0;
    await RewardBurst.show(
      launcher.currentContext!,
      kind: RewardKind.coin,
      amount: 5,
      from: _source,
      onComplete: () => completed++,
    );
    await tester.pump();
    expect(find.byType(RewardBurst), findsNothing);
    expect(completed, 1);
  });
}
