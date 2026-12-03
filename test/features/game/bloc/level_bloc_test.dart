import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';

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
      final bloc = LevelBloc(level: puzzle());
      expect(bloc.state.status, LevelStatus.idle);
      expect(bloc.state.levelNumber, 7);
      expect(bloc.state.board, bloc.state.initial);
      expect(bloc.state.moves, 0);
      expect(bloc.state.undosLeft, LevelBloc.maxUndos);
      expect(bloc.state.selected, isNull);
    });

    blocTest<LevelBloc, LevelPlayState>(
      'tapping a non-empty bottle selects it',
      build: () => LevelBloc(level: puzzle()),
      act: (b) => b.add(const BottleTapped(0)),
      expect: () => [
        isA<LevelPlayState>().having((s) => s.selected, 'selected', 0),
      ],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'tapping an empty bottle with nothing selected does nothing',
      build: () => LevelBloc(level: puzzle()),
      act: (b) => b.add(const BottleTapped(2)),
      expect: () => <LevelPlayState>[],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'tapping the selected bottle again deselects it',
      build: () => LevelBloc(level: puzzle()),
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
      build: () => LevelBloc(level: puzzle()),
      act: (b) => b
        ..add(const BottleTapped(-1))
        ..add(const BottleTapped(99)),
      expect: () => <LevelPlayState>[],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'a legal pour starts the animation and updates the board',
      build: () => LevelBloc(level: puzzle()),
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
      build: () => LevelBloc(level: puzzle()),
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
      build: () => LevelBloc(level: puzzle()),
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
      build: () => LevelBloc(level: puzzle()),
      act: (b) => b.add(const PourAnimationFinished()),
      expect: () => <LevelPlayState>[],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'tapping a bottle with a different top color switches the selection',
      build: () => LevelBloc(level: puzzle()),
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
      'solving the level reports won with stars',
      build: () => LevelBloc(level: oneMoveToWin()),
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
      build: () => LevelBloc(level: leadsToStuck()),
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
      build: () => LevelBloc(level: puzzle()),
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
      build: () => LevelBloc(level: puzzle()),
      act: (b) => b.add(const UndoPressed()),
      expect: () => <LevelPlayState>[],
    );

    test('undo stops when the free undos run out', () async {
      final bloc = LevelBloc(level: pingPong());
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
      build: () => LevelBloc(level: puzzle()),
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
      build: () => LevelBloc(level: puzzle()),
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
      build: () => LevelBloc(level: leadsToStuck()),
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
      build: () => LevelBloc(level: puzzle()),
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
      build: () => LevelBloc(level: puzzle()),
      act: (b) => b
        ..add(const HintPressed())
        ..add(const BottleTapped(0)),
      skip: 1,
      expect: () => [
        isA<LevelPlayState>().having((s) => s.hint, 'hint', isNull),
      ],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'using a hint caps the star rating at 1',
      build: () => LevelBloc(level: oneMoveToWin()),
      act: (b) => b
        ..add(const HintPressed())
        ..add(const BottleTapped(1))
        ..add(const BottleTapped(0))
        ..add(const PourAnimationFinished()),
      skip: 3,
      expect: () => [
        isA<LevelPlayState>()
            .having((s) => s.status, 'status', LevelStatus.won)
            .having((s) => s.stars, 'stars', 1),
      ],
    );

    blocTest<LevelBloc, LevelPlayState>(
      'input is ignored after winning',
      build: () => LevelBloc(level: oneMoveToWin()),
      act: (b) => b
        ..add(const BottleTapped(1))
        ..add(const BottleTapped(0))
        ..add(const PourAnimationFinished())
        ..add(const BottleTapped(0))
        ..add(const ExtraBottlePressed())
        ..add(const UndoPressed()),
      expect: () => hasLength(3),
    );
  });
}
