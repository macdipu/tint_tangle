import 'package:test/test.dart';
import 'package:tint_engine/tint_engine.dart';

void main() {
  group('small bottle', () {
    test('holds one layer less', () {
      final s = SmallBottles.apply(
        LevelState.fromLayers(const [
          [0, 0, 0, 0],
          [],
        ]),
        1,
      );
      expect(s.bottles[1].capacity, 3);
      final r = PourRules.pour(s, 0, 1)!;
      expect(r.move.count, 3);
      expect(r.state.bottles[1].isFull, isTrue);
    });

    test('full of one color is not a finished color', () {
      final b = Bottle(const [2, 2, 2], capacity: 3);
      expect(b.isComplete, isFalse);
      expect(Bottle(const [2, 2, 2, 2]).isComplete, isTrue);
    });

    test('does not open a lock', () {
      final s = LevelState.fromLayers(
        const [
          [1, 1, 1],
          [1, 2, 3],
          [],
        ],
        capacities: const {0: 3},
        locks: const {1: 1},
      );
      expect(s.isLocked(1), isTrue);
    });

    test('the board is not won while a color is split across it', () {
      final s = LevelState.fromLayers(
        const [
          [0, 0, 0],
          [0],
        ],
        capacities: const {0: 3},
      );
      expect(s.isWon, isFalse);
    });
  });

  group('SmallBottles', () {
    test('level 151, then normal-slot levels', () {
      expect(SmallBottles.wanted(150), isFalse);
      expect(SmallBottles.wanted(151), isTrue);
      expect(SmallBottles.wanted(152), isTrue); // normal
      expect(SmallBottles.wanted(155), isFalse); // hard
      expect(SmallBottles.wanted(160), isFalse); // boss
    });

    test('never overlaps a lock slot', () {
      for (var n = 152; n <= 300; n++) {
        expect(
          SmallBottles.wanted(n) && LockedBottles.wanted(n),
          isFalse,
          reason: 'level $n',
        );
      }
    });

    test('candidates are empty normal bottles, last first', () {
      final s = LevelState.fromLayers(const [
        [0, 1],
        [],
        [1, 0],
        [],
      ]);
      expect(SmallBottles.candidates(s), [3, 1]);
    });
  });
}
