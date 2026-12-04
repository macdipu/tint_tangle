import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/widgets/game_overlay.dart';
import 'package:tint_tangle/features/game/widgets/stuck_panel.dart';
import 'package:tint_tangle/features/game/widgets/win_panel.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

import 'game_harness.dart';

/// Pouring 0 -> 1 leaves no legal move: a stuck position.
final _leadsToStuck = LevelData(
  number: 4,
  board: LevelState.fromLayers(const [
    [1, 2],
    [3, 4, 2],
    [5, 5, 5, 5],
  ]),
  par: 3,
);

/// One pour (1 -> 0) wins.
final _oneMoveToWin = LevelData(
  number: 4,
  board: LevelState.fromLayers(const [
    [1, 1, 1],
    [1],
  ]),
  par: 1,
);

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

  GameOverlay overlay() => GameOverlay(
    reward: reward,
    doubled: doubled,
    coinTarget: target,
    onDouble: () {},
    onNext: () {},
  );

  Future<void> pour(WidgetTester tester, int from, int to) async {
    h.bloc!
      ..add(BottleTapped(from))
      ..add(BottleTapped(to))
      ..add(const PourAnimationFinished());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('nothing while playing', (tester) async {
    await tester.pumpWidget(h.wrap(overlay()));
    expect(find.byType(WinPanel), findsNothing);
    expect(find.byType(StuckPanel), findsNothing);
  });

  testWidgets('stuck: the sheet slides up and Restart clears it', (
    tester,
  ) async {
    await tester.pumpWidget(h.wrap(overlay(), level: _leadsToStuck));
    await pour(tester, 0, 1);
    expect(h.bloc!.state.status, LevelStatus.stuck);
    expect(find.byType(StuckPanel), findsOneWidget);

    await tester.tap(find.widgetWithText(GameButton, 'Restart'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(StuckPanel), findsNothing);
  });

  testWidgets('won: the win panel pops in', (tester) async {
    await tester.pumpWidget(h.wrap(overlay(), level: _oneMoveToWin));
    await pour(tester, 1, 0);
    expect(h.bloc!.state.isWon, isTrue);
    expect(find.byType(WinPanel), findsOneWidget);
    // Let the star stamps finish so no timer is left.
    await tester.pump(const Duration(seconds: 2));
  });
}
