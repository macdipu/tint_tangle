import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/features/economy/helper_item.dart';
import 'package:tint_tangle/features/economy/helper_wallet.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';

/// Bloc with the solver run inline (no isolate) so tests stay synchronous.
LevelBloc make(
  LevelData data, {
  HelperWallet wallet = const FreeWallet(),
  HintFinder? findHint,
}) => LevelBloc(
  level: data,
  wallet: wallet,
  findHint: findHint ?? (b) async => const Solver(maxNodes: 30000).hint(b),
);

LevelData level(List<List<int>> layers, {int par = 5}) =>
    LevelData(number: 7, board: LevelState.fromLayers(layers), par: par);

/// Solvable puzzle with room to move.
LevelData puzzle() => level(const [
  [1, 2, 1, 2],
  [2, 1, 2, 1],
  [],
]);

/// One pour (1 -> 0) wins the level.
LevelData oneMoveToWin() => level(const [
  [1, 1, 1],
  [1],
], par: 1);

/// Bottle 0 can be poured into the empty bottle 2 and back, forever.
LevelData pingPong() => level(const [
  [1, 1],
  [2],
  [],
]);

/// Pouring 0 -> 1 leaves no legal move: a stuck position.
LevelData leadsToStuck() => level(const [
  [1, 2],
  [3, 4, 2],
  [5, 5, 5, 5],
]);

void main() {
  group('LevelBloc', () {
    test('starts idle with the level loaded', () {
      final bloc = make(puzzle());
      expect(bloc.state.status, LevelStatus.idle);
      expect(bloc.state.levelNumber, 7);
      expect(bloc.state.board, bloc.state.initial);
      expect(bloc.state.moves, 0);
      expect(bloc.state.undosLeft, LevelBloc.maxUndos);
      expect(bloc.state.selected, isNull);
    });

    blocTest<LevelBloc, LevelPlayState>(
      'tapping a non-empty bottle selects it',
      build: () => make(puzzle()),
      act: (b) => b.add(const BottleTapped(0)),
      expect: () => [
        isA<LevelPlayState>().having((s) => s.selected, 'selected', 0),
      ],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'tapping an empty bottle with nothing selected does nothing',
      build: () => make(puzzle()),
      act: (b) => b.add(const BottleTapped(2)),
      expect: () => <LevelPlayState>[],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'tapping the selected bottle again deselects it',
      build: () => make(puzzle()),
      act: (b) => b
        ..add(const BottleTapped(0))
        ..add(const BottleTapped(0)),
      expect: () => [
        isA<LevelPlayState>().having((s) => s.selected, 'selected', 0),
        isA<LevelPlayState>().having((s) => s.selected, 'selected', isNull),
      ],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'ignores out of range taps',
      build: () => make(puzzle()),
      act: (b) => b
        ..add(const BottleTapped(-1))
        ..add(const BottleTapped(99)),
      expect: () => <LevelPlayState>[],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'a legal pour starts the animation and updates the board',
      build: () => make(puzzle()),
      act: (b) => b
        ..add(const BottleTapped(0))
        ..add(const BottleTapped(2)),
      skip: 1,
      expect: () => [
        isA<LevelPlayState>()
            .having((s) => s.status, 'status', LevelStatus.animating)
            .having((s) => s.selected, 'selected', isNull)
            .having(
              (s) => s.pendingMove,
              'pendingMove',
              const Move(from: 0, to: 2, count: 1, color: 2),
            )
            .having((s) => s.moves, 'moves', 1)
            .having((s) => s.board.bottles[0].layers, 'src', [1, 2, 1])
            .having((s) => s.board.bottles[2].layers, 'dst', [2]),
      ],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'taps are ignored while a pour animates',
      build: () => make(puzzle()),
      act: (b) => b
        ..add(const BottleTapped(0))
        ..add(const BottleTapped(2))
        ..add(const BottleTapped(1))
        ..add(const BottleTapped(2)),
      // select, pour; the last two taps add nothing.
      expect: () => hasLength(2),
    );

    blocTest<LevelBloc, LevelPlayState>(
      'finishing the animation returns to idle',
      build: () => make(puzzle()),
      act: (b) => b
        ..add(const BottleTapped(0))
        ..add(const BottleTapped(2))
        ..add(const PourAnimationFinished()),
      skip: 2,
      expect: () => [
        isA<LevelPlayState>()
            .having((s) => s.status, 'status', LevelStatus.idle)
            .having((s) => s.pendingMove, 'pendingMove', isNull),
      ],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'finishing without a pour is ignored',
      build: () => make(puzzle()),
      act: (b) => b.add(const PourAnimationFinished()),
      expect: () => <LevelPlayState>[],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'tapping a bottle with a different top color switches the selection',
      build: () => make(puzzle()),
      act: (b) => b
        ..add(const BottleTapped(0)) // top 2
        ..add(const BottleTapped(1)), // top 1: illegal pour
      expect: () => [
        isA<LevelPlayState>().having((s) => s.selected, 'selected', 0),
        isA<LevelPlayState>()
            .having((s) => s.selected, 'selected', 1)
            .having((s) => s.invalidTick, 'invalidTick', 0),
      ],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'pouring onto a full bottle of the same color is rejected with feedback',
      build: () => LevelBloc(
        level: level(const [
          [1, 1, 2, 3],
          [2, 2, 2, 3],
          [],
        ]),
      ),
      act: (b) => b
        ..add(const BottleTapped(0))
        ..add(const BottleTapped(1)),
      expect: () => [
        isA<LevelPlayState>().having((s) => s.selected, 'selected', 0),
        isA<LevelPlayState>()
            .having((s) => s.invalidTick, 'invalidTick', 1)
            .having((s) => s.invalidIndex, 'invalidIndex', 1)
            .having((s) => s.selected, 'selection kept', 0)
            .having((s) => s.moves, 'moves', 0),
      ],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'a locked bottle shakes instead of being picked up or filled',
      build: () => LevelBloc(
        level: LevelData(
          number: 101,
          board: LevelState.fromLayers(
            const [
              [1, 1, 2, 2],
              [2, 2, 1, 1],
              [3, 3, 3],
              [],
            ],
            locks: const {2: 1},
          ),
          par: 5,
        ),
      ),
      act: (b) => b
        ..add(const BottleTapped(2))
        ..add(const BottleTapped(0))
        ..add(const BottleTapped(2)),
      expect: () => [
        isA<LevelPlayState>()
            .having((s) => s.invalidIndex, 'invalidIndex', 2)
            .having((s) => s.selected, 'selected', isNull),
        isA<LevelPlayState>().having((s) => s.selected, 'selected', 0),
        isA<LevelPlayState>()
            .having((s) => s.invalidTick, 'invalidTick', 2)
            .having((s) => s.moves, 'moves', 0),
      ],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'solving the level reports won with stars',
      build: () => make(oneMoveToWin()),
      act: (b) => b
        ..add(const BottleTapped(1))
        ..add(const BottleTapped(0))
        ..add(const PourAnimationFinished()),
      skip: 2,
      expect: () => [
        isA<LevelPlayState>()
            .having((s) => s.status, 'status', LevelStatus.won)
            .having((s) => s.stars, 'stars', 3)
            .having((s) => s.moves, 'moves', 1),
      ],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'a pour that leaves no move reports stuck',
      build: () => make(leadsToStuck()),
      act: (b) => b
        ..add(const BottleTapped(0))
        ..add(const BottleTapped(1))
        ..add(const PourAnimationFinished()),
      skip: 2,
      expect: () => [
        isA<LevelPlayState>().having(
          (s) => s.status,
          'status',
          LevelStatus.stuck,
        ),
      ],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'undo reverts the last pour and uses one undo',
      build: () => make(puzzle()),
      act: (b) => b
        ..add(const BottleTapped(0))
        ..add(const BottleTapped(2))
        ..add(const PourAnimationFinished())
        ..add(const UndoPressed()),
      skip: 3,
      expect: () => [
        isA<LevelPlayState>()
            .having((s) => s.board, 'board', puzzle().board)
            .having((s) => s.moves, 'moves', 0)
            .having((s) => s.undosLeft, 'undosLeft', LevelBloc.maxUndos - 1)
            .having((s) => s.status, 'status', LevelStatus.idle),
      ],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'undo with no moves does nothing',
      build: () => make(puzzle()),
      act: (b) => b.add(const UndoPressed()),
      expect: () => <LevelPlayState>[],
    );

    test('undo stops when the free undos run out', () async {
      final bloc = make(pingPong());
      // Make 6 moves and try to undo all of them.
      const pours = [(0, 2), (2, 0), (0, 2), (2, 0), (0, 2), (2, 0)];
      for (final (from, to) in pours) {
        bloc
          ..add(BottleTapped(from))
          ..add(BottleTapped(to))
          ..add(const PourAnimationFinished());
      }
      await bloc.stream.firstWhere(
        (s) => s.moves == 6 && s.status != LevelStatus.animating,
      );
      for (var i = 0; i < 6; i++) {
        bloc.add(const UndoPressed());
      }
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.undosLeft, 0);
      expect(bloc.state.moves, 1, reason: 'only 5 undos allowed');
      await bloc.close();
    });

    blocTest<LevelBloc, LevelPlayState>(
      'restart resets the board and counts the restart',
      build: () => make(puzzle()),
      act: (b) => b
        ..add(const BottleTapped(0))
        ..add(const BottleTapped(2))
        ..add(const PourAnimationFinished())
        ..add(const RestartPressed()),
      skip: 3,
      expect: () => [
        isA<LevelPlayState>()
            .having((s) => s.board, 'board', puzzle().board)
            .having((s) => s.moves, 'moves', 0)
            .having((s) => s.restarts, 'restarts', 1)
            .having((s) => s.undosLeft, 'undosLeft', LevelBloc.maxUndos)
            .having((s) => s.status, 'status', LevelStatus.idle),
      ],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'extra bottle adds one empty bottle, once',
      build: () => make(puzzle()),
      act: (b) => b
        ..add(const ExtraBottlePressed())
        ..add(const ExtraBottlePressed()),
      expect: () => [
        isA<LevelPlayState>()
            .having((s) => s.board.bottleCount, 'bottles', 4)
            .having((s) => s.board.bottles.last.isEmpty, 'new is empty', true)
            .having((s) => s.extraBottlesUsed, 'used', 1)
            .having((s) => s.canAddBottle, 'canAddBottle', false),
      ],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'extra bottle rescues a stuck level',
      build: () => make(leadsToStuck()),
      act: (b) => b
        ..add(const BottleTapped(0))
        ..add(const BottleTapped(1))
        ..add(const PourAnimationFinished())
        ..add(const ExtraBottlePressed()),
      skip: 3,
      expect: () => [
        isA<LevelPlayState>()
            .having((s) => s.status, 'status', LevelStatus.idle)
            .having((s) => PourRules.isStuck(s.board), 'stuck', false),
      ],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'hint suggests a legal move and counts as a helper',
      build: () => make(puzzle()),
      act: (b) => b.add(const HintPressed()),
      expect: () => [
        isA<LevelPlayState>()
            .having((s) => s.hintsUsed, 'hintsUsed', 1)
            .having(
              (s) => PourRules.canPour(s.board, s.hint!.from, s.hint!.to),
              'hint is legal',
              true,
            ),
      ],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'a hint is cleared once the player moves',
      build: () => make(puzzle()),
      act: (b) async {
        b.add(const HintPressed());
        await Future<void>.delayed(Duration.zero);
        b.add(const BottleTapped(0));
      },
      skip: 1,
      expect: () => [
        isA<LevelPlayState>().having((s) => s.hint, 'hint', isNull),
      ],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'using a hint caps the star rating at 1',
      build: () => make(oneMoveToWin()),
      act: (b) async {
        b.add(const HintPressed());
        await Future<void>.delayed(Duration.zero);
        b
          ..add(const BottleTapped(1))
          ..add(const BottleTapped(0))
          ..add(const PourAnimationFinished());
      },
      skip: 3,
      expect: () => [
        isA<LevelPlayState>()
            .having((s) => s.status, 'status', LevelStatus.won)
            .having((s) => s.stars, 'stars', 1),
      ],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'input is ignored after winning',
      build: () => make(oneMoveToWin()),
      act: (b) => b
        ..add(const BottleTapped(1))
        ..add(const BottleTapped(0))
        ..add(const PourAnimationFinished())
        ..add(const BottleTapped(0))
        ..add(const ExtraBottlePressed())
        ..add(const UndoPressed()),
      expect: () => hasLength(3),
    );
    group('helpers and coins', () {
      test('the default hint runs the solver in an isolate', () async {
        final bloc = LevelBloc(level: puzzle())..add(const HintPressed());
        final s = await bloc.stream.firstWhere((s) => s.hint != null);
        expect(PourRules.canPour(s.board, s.hint!.from, s.hint!.to), isTrue);
        await bloc.close();
      });

      test('hint with no winning move charges nothing', () async {
        final wallet = FakeWallet(500);
        final bloc = make(puzzle(), wallet: wallet, findHint: (_) async => null)
          ..add(const HintPressed());
        await Future<void>.delayed(Duration.zero);
        expect(wallet.coins, 500);
        expect(bloc.state.hint, isNull);
        expect(bloc.state.hintsUsed, 0);
        expect(bloc.state.helperResult?.outcome, HelperOutcome.noHint);
        await bloc.close();
      });

      test('hint charges once when a move is found', () async {
        final wallet = FakeWallet(500);
        final bloc = make(puzzle(), wallet: wallet)..add(const HintPressed());
        await Future<void>.delayed(Duration.zero);
        expect(wallet.coins, 500 - CoinRules.hintPrice);
        expect(bloc.state.hint, isNotNull);
        expect(bloc.state.helperResult?.outcome, HelperOutcome.paidCoins);
        await bloc.close();
      });

      test('double tap on hint pays once', () async {
        final wallet = FakeWallet(500);
        final bloc = make(puzzle(), wallet: wallet)
          ..add(const HintPressed())
          ..add(const HintPressed());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(wallet.coins, 500 - CoinRules.hintPrice);
        expect(bloc.state.hintsUsed, 1);
        await bloc.close();
      });

      test('double tap on extra bottle pays once', () async {
        final wallet = FakeWallet(500);
        final bloc = make(puzzle(), wallet: wallet)
          ..add(const ExtraBottlePressed())
          ..add(const ExtraBottlePressed());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(wallet.coins, 500 - CoinRules.extraBottlePrice);
        expect(bloc.state.extraBottlesUsed, 1);
        await bloc.close();
      });

      test('short of coins applies nothing and says so', () async {
        final wallet = FakeWallet(10);
        final bloc = make(puzzle(), wallet: wallet)
          ..add(const ExtraBottlePressed());
        await Future<void>.delayed(Duration.zero);
        expect(wallet.coins, 10);
        expect(bloc.state.extraBottlesUsed, 0);
        expect(bloc.state.helperResult?.outcome, HelperOutcome.shortOfCoins);
        await bloc.close();
      });

      test('helpers paid by an ad cost no coins', () async {
        final wallet = FakeWallet(0);
        final bloc = make(puzzle(), wallet: wallet)
          ..add(const ExtraBottlePressed(free: true));
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.extraBottlesUsed, 1);
        expect(bloc.state.helperResult?.outcome, HelperOutcome.paidAd);
        await bloc.close();
      });

      test('restart keeps a bought bottle and the helper count', () async {
        final bloc = make(puzzle())..add(const ExtraBottlePressed());
        await Future<void>.delayed(Duration.zero);
        bloc
          ..add(const HintPressed())
          ..add(const RestartPressed());
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.board.bottleCount, 4);
        expect(bloc.state.moves, 0);
        expect(bloc.state.extraBottlesUsed, 1);
        expect(bloc.state.hintsUsed, 1);
        expect(bloc.state.canAddBottle, isFalse);
        await bloc.close();
      });

      test('a held helper is used before any coins', () async {
        final wallet = FakeWallet(500, items: {HelperItem.extraBottle: 1});
        final bloc = make(puzzle(), wallet: wallet)
          ..add(const ExtraBottlePressed());
        await Future<void>.delayed(Duration.zero);
        expect(wallet.coins, 500);
        expect(wallet.items[HelperItem.extraBottle], 0);
        expect(bloc.state.helperResult?.outcome, HelperOutcome.usedItem);
        await bloc.close();
      });

      test('each hint in a level costs more than the last', () async {
        final wallet = FakeWallet(1000);
        final bloc = make(puzzle(), wallet: wallet);
        final first = bloc.state.helperPrice(HelperKind.hint);
        bloc.add(const HintPressed());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        // Taking the hinted pour clears it, so another hint can be asked.
        final hint = bloc.state.hint!;
        bloc
          ..add(BottleTapped(hint.from))
          ..add(BottleTapped(hint.to))
          ..add(const PourAnimationFinished());
        await Future<void>.delayed(Duration.zero);
        final second = bloc.state.helperPrice(HelperKind.hint);
        expect(first, CoinRules.hintPrice);
        expect(second, greaterThan(first));
        bloc.add(const HintPressed());
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(wallet.coins, 1000 - first - second);
        await bloc.close();
      });

      test('a second bottle in the same level is not sold', () async {
        final wallet = FakeWallet(1000);
        final bloc = make(puzzle(), wallet: wallet)
          ..add(const ExtraBottlePressed());
        await Future<void>.delayed(Duration.zero);
        // The level allows one bottle: a second press pays nothing.
        bloc.add(const ExtraBottlePressed());
        await Future<void>.delayed(Duration.zero);
        expect(wallet.coins, 1000 - CoinRules.extraBottlePrice);
        await bloc.close();
      });
    });

    group('undo pack', () {
      Future<LevelBloc> outOfUndos(HelperWallet wallet) async {
        final bloc = make(pingPong(), wallet: wallet);
        // Pour back and forth, undoing each time, until no undos are left.
        for (var i = 0; i < LevelBloc.maxUndos; i++) {
          bloc
            ..add(const BottleTapped(0))
            ..add(const BottleTapped(2))
            ..add(const PourAnimationFinished())
            ..add(const UndoPressed());
        }
        bloc
          ..add(const BottleTapped(0))
          ..add(const BottleTapped(2))
          ..add(const PourAnimationFinished());
        await Future<void>.delayed(Duration.zero);
        return bloc;
      }

      test('is only for sale once free undos run out', () async {
        final bloc = make(pingPong());
        expect(bloc.state.canBuyUndos, isFalse);
        await bloc.close();
        final spent = await outOfUndos(const FreeWallet());
        expect(spent.state.undosLeft, 0);
        expect(spent.state.canBuyUndos, isTrue);
        await spent.close();
      });

      test('adds five undos for coins', () async {
        final wallet = FakeWallet(500);
        final bloc = await outOfUndos(wallet);
        bloc.add(const UndoPackPressed());
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.undosLeft, HelperItem.undosPerPack);
        expect(bloc.state.undoPacksUsed, 1);
        expect(wallet.coins, 500 - CoinRules.undoPackPrice);
        expect(bloc.state.canUndo, isTrue);
        await bloc.close();
      });

      test('a free pack after an ad costs nothing', () async {
        final wallet = FakeWallet(0);
        final bloc = await outOfUndos(wallet);
        bloc.add(const UndoPackPressed(free: true));
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.undosLeft, HelperItem.undosPerPack);
        expect(bloc.state.helperResult?.outcome, HelperOutcome.paidAd);
        await bloc.close();
      });
    });
  });
}
