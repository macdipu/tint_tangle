import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/bloc/loop_detector.dart';

LevelData level(List<List<int>> layers) =>
    LevelData(number: 7, board: LevelState.fromLayers(layers), par: 5);

/// Only bottle 0 can move, into the empty bottle and back: no useful pour,
/// so the bloc calls it stuck (the hard sheet), not circling.
LevelData pingPong() => level(const [
  [1, 1],
  [2],
  [],
]);

/// Room to wander: three bottles of two colours and two empties.
LevelData roomy() => level(const [
  [1, 2, 1, 2],
  [2, 1, 2, 1],
  [],
  [],
]);

extension on LevelBloc {
  void pour(int from, int to) => this
    ..add(BottleTapped(from))
    ..add(BottleTapped(to))
    ..add(const PourAnimationFinished());

  /// Moves one layer into an empty bottle, then shuffles it between the two
  /// empties: bottle order does not count, so that is the same position
  /// three times.
  void goRound() => this
    ..pour(0, 2)
    ..pour(2, 3)
    ..pour(3, 2);
}

bool circling(LevelPlayState s) => s.circling;

void main() {
  group('LoopDetector', () {
    test('flags the third visit to the same position', () {
      final d = LoopDetector('a');
      expect(d.visit('b'), isFalse);
      expect(d.visit('a'), isFalse); // a: 2
      expect(d.visit('a'), isTrue); // a: 3
    });

    test('flags a long run of pours that find nothing new', () {
      final d = LoopDetector('a', repeatLimit: 100, staleLimit: 4);
      for (final k in ['b', 'c']) {
        expect(d.visit(k), isFalse);
      }
      expect(d.visit('a'), isFalse);
      expect(d.visit('b'), isFalse);
      expect(d.visit('c'), isFalse);
      expect(d.visit('a'), isTrue, reason: '4 pours with no new position');
    });

    test('a new position clears the stale run', () {
      final d = LoopDetector('a', repeatLimit: 100, staleLimit: 2);
      expect(d.visit('a'), isFalse);
      expect(d.visit('b'), isFalse);
      expect(d.visit('a'), isFalse);
      expect(d.visit('b'), isTrue);
    });

    test('an undone pour does not count as a visit', () {
      final d = LoopDetector('a')
        ..visit('b')
        ..leave('b')
        ..visit('b')
        ..leave('b');
      expect(d.visit('b'), isFalse, reason: 'b counted once');
    });

    test('reset forgets earlier visits', () {
      final d = LoopDetector('a')
        ..visit('a')
        ..reset('a');
      expect(d.visit('a'), isFalse);
      expect(d.visit('a'), isTrue);
    });
  });

  group('LevelBloc loop detection', () {
    blocTest<LevelBloc, LevelPlayState>(
      'a position reached three times shows "going in circles"',
      build: () => LevelBloc(level: roomy()),
      act: (b) => b.goRound(),
      verify: (b) {
        expect(b.state.circling, isTrue);
        expect(b.state.status, LevelStatus.idle);
        expect(b.state.moves, 3);
      },
    );

    blocTest<LevelBloc, LevelPlayState>(
      'two visits are not yet a loop',
      build: () => LevelBloc(level: roomy()),
      act: (b) => b
        ..pour(0, 2)
        ..pour(2, 3),
      verify: (b) => expect(b.state.circling, isFalse),
    );

    blocTest<LevelBloc, LevelPlayState>(
      'a real dead end stays the stuck sheet, not circling',
      build: () => LevelBloc(level: pingPong()),
      act: (b) => b
        ..pour(0, 2)
        ..pour(2, 0),
      verify: (b) {
        expect(b.state.status, LevelStatus.stuck);
        expect(b.state.circling, isFalse);
      },
    );

    blocTest<LevelBloc, LevelPlayState>(
      'pour and undo, over and over, is exploring, not looping',
      build: () => LevelBloc(level: roomy()),
      act: (b) {
        for (var i = 0; i < 4; i++) {
          b
            ..pour(0, 2)
            ..add(const UndoPressed());
        }
      },
      verify: (b) {
        expect(b.state.circling, isFalse);
        expect(b.state.moves, 0);
      },
    );

    blocTest<LevelBloc, LevelPlayState>(
      'many pours with nothing new trips the stale limit',
      build: () => LevelBloc(
        level: roomy(),
        loops: LoopDetector(
          roomy().board.canonicalKey,
          repeatLimit: 100,
          staleLimit: 3,
        ),
      ),
      act: (b) => b
        ..pour(0, 2) // new
        ..pour(2, 3) // same position: the top moved to another empty
        ..pour(3, 2)
        ..pour(2, 3),
      verify: (b) => expect(b.state.circling, isTrue),
    );

    blocTest<LevelBloc, LevelPlayState>(
      'closing the sheet clears it and the count starts afresh',
      build: () => LevelBloc(level: roomy()),
      act: (b) => b
        ..goRound()
        ..add(const CirclingDismissed())
        ..pour(2, 3),
      verify: (b) {
        expect(b.state.circling, isFalse);
        expect(b.state.moves, 4);
      },
    );

    blocTest<LevelBloc, LevelPlayState>(
      'undo from the sheet clears it',
      build: () => LevelBloc(level: roomy()),
      act: (b) => b
        ..goRound()
        ..add(const UndoPressed()),
      verify: (b) => expect(b.state.circling, isFalse),
    );

    blocTest<LevelBloc, LevelPlayState>(
      'restart clears it and forgets the old visits',
      build: () => LevelBloc(level: roomy()),
      act: (b) => b
        ..goRound()
        ..add(const RestartPressed())
        ..pour(0, 2)
        ..pour(2, 3),
      verify: (b) {
        expect(b.state.circling, isFalse);
        expect(b.state.restarts, 1);
      },
    );

    blocTest<LevelBloc, LevelPlayState>(
      'an extra bottle clears it',
      build: () => LevelBloc(level: roomy()),
      act: (b) async {
        b.goRound();
        await Future<void>.delayed(Duration.zero);
        b.add(const ExtraBottlePressed(free: true));
      },
      verify: (b) {
        expect(b.state.circling, isFalse);
        expect(b.state.extraBottlesUsed, 1);
      },
    );

    blocTest<LevelBloc, LevelPlayState>(
      'emits circling once, on the looping pour',
      build: () => LevelBloc(level: roomy()),
      act: (b) => b.goRound(),
      // Pick up, pour, settle for each of the three pours.
      expect: () => [
        for (var i = 0; i < 8; i++)
          isA<LevelPlayState>().having(circling, 'circling', false),
        isA<LevelPlayState>().having(circling, 'circling', true),
      ],
    );
  });
}
