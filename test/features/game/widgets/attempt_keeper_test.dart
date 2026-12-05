import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/data/repositories/attempt_repository.dart';
import 'package:tint_tangle/features/game/attempt/level_attempt.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/widgets/attempt_keeper.dart';
import 'package:tint_tangle/l10n/l10n.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

import 'game_harness.dart';

final AppLocalizations _l10n = lookupAppLocalizations(const Locale('en'));

void main() {
  const slot = 'level:7';
  late GameHarness h;
  late FakeAttemptRepository repo;
  final show = ValueNotifier(true);

  setUp(() {
    h = GameHarness();
    repo = FakeAttemptRepository();
    show.value = true;
  });
  tearDown(() => h.dispose());

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      h.wrap(
        RepositoryProvider<AttemptRepository>.value(
          value: repo,
          child: GameToastHost(
            child: ValueListenableBuilder<bool>(
              valueListenable: show,
              builder: (_, on, _) => on
                  ? const AttemptKeeper(slot: slot, child: SizedBox.expand())
                  : const SizedBox.expand(),
            ),
          ),
        ),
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
  }

  Future<void> leave(WidgetTester tester) async {
    show.value = false;
    await tester.pump();
  }

  Future<void> drainToasts(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  }

  testWidgets('leaving after a pour saves the attempt', (tester) async {
    await pump(tester);
    await pour(tester, 0, 2);
    await leave(tester);

    expect(repo.saved?.slot, slot);
    expect(repo.saved?.pours, [(from: 0, to: 2)]);
  });

  testWidgets('the app going to the background saves the attempt', (
    tester,
  ) async {
    await pump(tester);
    await pour(tester, 0, 2);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    expect(repo.saves, 1);
    expect(repo.saved?.pours, hasLength(1));
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  testWidgets('leaving an untouched level keeps no save', (tester) async {
    repo.saved = const LevelAttempt(
      slot: slot,
      initialKey: 'old',
      pours: [],
      undosLeft: 5,
      extraBottlesUsed: 0,
      hintsUsed: 1,
      restarts: 0,
    );
    await pump(tester);
    await leave(tester);
    expect(repo.saved, isNull);
  });

  testWidgets('a restored attempt says so; Restart starts fresh', (
    tester,
  ) async {
    // Open the level from a save with one pour made.
    final attempt = LevelAttempt(
      slot: slot,
      initialKey: puzzle().board.canonicalKey,
      pours: const [(from: 0, to: 2)],
      undosLeft: LevelBloc.maxUndos,
      extraBottlesUsed: 0,
      hintsUsed: 0,
      restarts: 0,
    );
    h.bloc = LevelBloc(level: puzzle(), resume: attempt.restore(puzzle()));
    await pump(tester);
    await tester.pump();
    expect(h.bloc!.state.moves, 1);
    expect(find.text(_l10n.attemptResumed), findsOneWidget);

    // Let the toast slide in before tapping its action.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Restart'));
    await tester.pump();
    await tester.pump();
    expect(h.bloc!.state.moves, 0);
    await drainToasts(tester);
  });

  testWidgets('a fresh level shows no resume toast', (tester) async {
    await pump(tester);
    await tester.pump();
    expect(find.text(_l10n.attemptResumed), findsNothing);
  });
}
