import 'package:test/test.dart';
import 'package:tint_engine/tint_engine.dart';

void main() {
  // Bottle 2 is locked until a bottle is full of color 0.
  LevelState board() => LevelState.fromLayers(
    const [
      [0, 0, 0, 1],
      [1, 1, 1, 0],
      [2, 2, 2, 2],
      [],
    ],
    locks: const {2: 0},
  );

  group('locked bottle', () {
    test('cannot be poured from or into while locked', () {
      final s = board();
      expect(s.isLocked(2), isTrue);
      expect(PourRules.canPour(s, 2, 3), isFalse);
      expect(
        PourRules.legalMoves(s).where((m) => m.from == 2 || m.to == 2),
        isEmpty,
      );
    });

    test('opens once a bottle is full of the key color', () {
      var s = board();
      s = PourRules.pour(s, 0, 3)!.state; // 1 to the empty bottle
      s = PourRules.pour(s, 1, 0)!.state; // 0 completes bottle 0
      expect(s.bottles[0].isSolved, isTrue);
      expect(s.isLocked(2), isFalse);
      expect(PourRules.canPour(s, 2, 3) || s.bottles[2].isSolved, isTrue);
    });

    test('an undo that breaks the key bottle locks it again', () {
      var s = board();
      s = PourRules.pour(s, 0, 3)!.state;
      final done = PourRules.pour(s, 1, 0)!;
      expect(done.state.isLocked(2), isFalse);
      final back = PourRules.undo(done.state, done.move);
      expect(back.isLocked(2), isTrue);
    });

    test('the lock survives pours, covering and extra bottles', () {
      final b = Bottle(const [1, 2, 3], lock: 0);
      expect(b.removeTop(1).lock, 0);
      expect(b.addTop(3, 1).lock, 0);
      expect(b.withHidden(1).lock, 0);
      expect(board().withExtraBottle().bottles[2].lock, 0);
    });

    test('the solver key tells locked and open bottles apart', () {
      final open = LevelState.fromLayers(const [
        [0, 1],
        [1, 0],
        [],
      ]);
      final locked = LevelState.fromLayers(
        const [
          [0, 1],
          [1, 0],
          [],
        ],
        locks: const {0: 2},
      );
      expect(locked.canonicalKey, isNot(open.canonicalKey));
    });

    test('the solver works around a lock', () {
      final s = LevelState.fromLayers(
        const [
          [0, 1, 0, 1],
          [1, 0, 1, 0],
          [2, 2, 3, 3],
          [3, 3, 2, 2],
          [],
          [],
        ],
        locks: const {3: 0},
      );
      final r = const Solver(maxNodes: 200000).solve(s);
      expect(r.isSolved, isTrue);
      var state = s;
      for (final m in r.moves) {
        state = PourRules.pour(state, m.from, m.to)!.state;
      }
      expect(state.isWon, isTrue);
    });
  });

  group('LockedBottles', () {
    test('only from level 101, on medium-or-harder slots', () {
      expect(LockedBottles.wanted(100), isFalse);
      expect(LockedBottles.wanted(101), isTrue);
      expect(LockedBottles.wanted(102), isFalse); // normal
      expect(LockedBottles.wanted(105), isTrue); // hard
      expect(LockedBottles.wanted(110), isTrue); // boss
      expect(LockedBottles.wanted(111), isFalse); // breather
    });

    test('candidates lock a filled bottle on a key it does not hold', () {
      final s = LevelState.fromLayers(const [
        [0, 1, 0, 1],
        [1, 2, 1, 2],
        [2, 0, 2, 0],
        [],
        [],
      ]);
      final c = LockedBottles.candidates(s, 7);
      expect(c, isNotEmpty);
      for (final (:bottle, :key) in c) {
        expect(s.bottles[bottle].isEmpty, isFalse);
        expect(s.bottles[bottle].layers, isNot(contains(key)));
      }
      expect(LockedBottles.candidates(s, 7), c);
    });
  });
}
