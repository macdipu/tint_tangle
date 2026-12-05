import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/data/repositories/tips_repository.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/widgets/game_tips.dart';
import 'package:tint_tangle/l10n/l10n.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

import 'game_harness.dart';

final AppLocalizations _l10n = lookupAppLocalizations(const Locale('en'));

void main() {
  late GameHarness h;
  late FakeTipsRepository tips;

  setUp(() => tips = FakeTipsRepository());
  tearDown(() => h.dispose());

  Future<void> pump(
    WidgetTester tester, {
    int coins = 500,
    int level = 7,
    LevelData? data,
  }) async {
    h = GameHarness(coins: coins);
    await h.load();
    await tester.pumpWidget(
      h.wrap(
        RepositoryProvider<TipsRepository>.value(
          value: tips,
          child: const GameToastHost(child: GameTips(child: SizedBox.expand())),
        ),
        level: data ?? puzzle(number: level),
      ),
    );
    await tester.pump();
  }

  Future<void> pour(WidgetTester tester, int from, int to) async {
    h.bloc!
      ..add(BottleTapped(from))
      ..add(BottleTapped(to))
      ..add(const PourAnimationFinished());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  /// Lets the toast time out so no timer outlives the test.
  Future<void> drain(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  }

  testWidgets('first pour with an affordable hint shows the hint tip once', (
    tester,
  ) async {
    await pump(tester);
    await pour(tester, 0, 2);

    expect(find.text(_l10n.tipHint), findsOneWidget);
    expect(tips.seen(GameTips.hintTip), isTrue);
    await drain(tester);

    await pour(tester, 1, 2);
    expect(find.text(_l10n.tipHint), findsNothing);
    await drain(tester);
  });

  testWidgets('no hint tip while the hint is not affordable', (tester) async {
    await pump(tester, coins: CoinRules.hintPrice - 1);
    await pour(tester, 0, 2);

    expect(find.text(_l10n.tipHint), findsNothing);
    expect(tips.seen(GameTips.hintTip), isFalse);
    await drain(tester);
  });

  testWidgets('tutorial levels get no tips', (tester) async {
    await pump(tester, level: 1);
    await pour(tester, 0, 2);

    expect(find.byType(GameToast), findsNothing);
    expect(tips.seenIds, isEmpty);
    await drain(tester);
  });

  testWidgets('using an extra bottle shows the bottle tip', (tester) async {
    await pump(tester);
    h.bloc!.add(const ExtraBottlePressed(free: true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text(_l10n.tipBottle), findsOneWidget);
    expect(tips.seen(GameTips.bottleTip), isTrue);
    await drain(tester);
  });

  testWidgets('covered layers get their tip once, at the start', (
    tester,
  ) async {
    final p = puzzle(number: 41);
    final covered = LevelData(
      number: 41,
      board: LevelState([for (final b in p.board.bottles) b.withHidden(2)]),
      par: p.par,
    );
    await pump(tester, data: covered);
    await tester.pump();
    expect(find.text(_l10n.tipHidden), findsOneWidget);
    expect(tips.seen(GameTips.hiddenTip), isTrue);
    await drain(tester);
  });

  testWidgets('a lock gets its tip first, covered layers wait', (tester) async {
    final p = puzzle(number: 101);
    final both = LevelData(
      number: 101,
      board: LevelState([
        p.board.bottles[0].withHidden(2).withLock(3),
        ...p.board.bottles.skip(1),
      ]),
      par: p.par,
    );
    await pump(tester, data: both);
    await tester.pump();
    expect(find.text(_l10n.tipLock), findsOneWidget);
    expect(find.text(_l10n.tipHidden), findsNothing);
    expect(tips.seen(GameTips.hiddenTip), isFalse);
    await drain(tester);
  });

  testWidgets('a small bottle gets its tip', (tester) async {
    final p = puzzle(number: 151);
    final small = LevelData(
      number: 151,
      board: LevelState([
        ...p.board.bottles.take(2),
        Bottle(const [], capacity: SmallBottles.capacity),
      ]),
      par: p.par,
    );
    await pump(tester, data: small);
    await tester.pump();
    expect(find.text(_l10n.tipSmall), findsOneWidget);
    await drain(tester);
  });

  testWidgets('no covered-layer tip on a plain board', (tester) async {
    await pump(tester);
    await tester.pump();
    expect(find.text(_l10n.tipHidden), findsNothing);
  });
}
