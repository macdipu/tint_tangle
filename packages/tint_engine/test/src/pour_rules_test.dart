import 'package:test/test.dart';
import 'package:tint_engine/tint_engine.dart';

LevelState state(List<List<int>> layers) => LevelState.fromLayers(layers);

void main() {
  group('canPour', () {
    test('rejects same bottle, bad index, empty source, full target', () {
      final s = state(const [
        [1, 2],
        [],
        [3, 3, 3, 3],
      ]);
      expect(PourRules.canPour(s, 0, 0), isFalse);
      expect(PourRules.canPour(s, -1, 0), isFalse);
      expect(PourRules.canPour(s, 0, 9), isFalse);
      expect(PourRules.canPour(s, 1, 0), isFalse, reason: 'empty source');
      expect(PourRules.canPour(s, 0, 2), isFalse, reason: 'full target');
    });

    test('allows pouring into empty bottle', () {
      final s = state(const [
        [1, 2],
        [],
      ]);
      expect(PourRules.canPour(s, 0, 1), isTrue);
    });

    test('allows same top color, rejects different top color', () {
      final s = state(const [
        [1, 2],
        [3, 2],
        [2, 3],
      ]);
      expect(PourRules.canPour(s, 0, 1), isTrue);
      expect(PourRules.canPour(s, 0, 2), isFalse);
    });
  });

  group('pour', () {
    test('moves the whole contiguous top run', () {
      final s = state(const [
        [1, 2, 2],
        [],
      ]);
      final r = PourRules.pour(s, 0, 1)!;
      expect(r.state.bottles[0].layers, [1]);
      expect(r.state.bottles[1].layers, [2, 2]);
      expect(r.move, const Move(from: 0, to: 1, count: 2, color: 2));
    });

    test('partial pour is limited by free space', () {
      final s = state(const [
        [1, 2, 2, 2],
        [3, 2, 2],
      ]);
      final r = PourRules.pour(s, 0, 1)!;
      expect(r.move.count, 2 - 1 + 0, reason: 'target has 1 free slot');
      expect(r.state.bottles[0].layers, [1, 2, 2]);
      expect(r.state.bottles[1].layers, [3, 2, 2, 2]);
    });

    test('returns null for illegal pour', () {
      final s = state(const [
        [1],
        [2],
      ]);
      expect(PourRules.pour(s, 0, 1), isNull);
    });

    test('does not mutate the original state', () {
      final s = state(const [
        [1, 2],
        [],
      ]);
      PourRules.pour(s, 0, 1);
      expect(s.bottles[0].layers, [1, 2]);
    });
  });

  group('undo', () {
    test('restores the previous state exactly', () {
      final s = state(const [
        [1, 2, 2],
        [3, 2],
        [],
      ]);
      for (final to in [1, 2]) {
        final r = PourRules.pour(s, 0, to)!;
        expect(PourRules.undo(r.state, r.move), s);
      }
    });

    test('undo restores a partial pour', () {
      final s = state(const [
        [1, 2, 2, 2],
        [3, 2, 2],
      ]);
      final r = PourRules.pour(s, 0, 1)!;
      expect(PourRules.undo(r.state, r.move), s);
    });
  });

  group('legalMoves and isStuck', () {
    test('lists every legal pour', () {
      final s = state(const [
        [1, 2],
        [2],
        [],
      ]);
      final moves = PourRules.legalMoves(s);
      expect(
        moves.map((m) => (m.from, m.to)),
        unorderedEquals([(0, 1), (0, 2), (1, 0), (1, 2)]),
      );
    });

    test('prunePointless skips uniform bottle into empty bottle', () {
      final s = state(const [
        [1, 1],
        [],
      ]);
      expect(PourRules.legalMoves(s), isNotEmpty);
      expect(PourRules.legalMoves(s, prunePointless: true), isEmpty);
    });

    test('stuck when nothing can move and level is not won', () {
      final s = state(const [
        [1, 2, 1, 2],
        [2, 1, 2, 1],
      ]);
      expect(PourRules.isStuck(s), isTrue);
    });

    test('a won level is never stuck', () {
      final s = state(const [
        [1, 1, 1, 1],
        [],
      ]);
      expect(PourRules.isStuck(s), isFalse);
    });
  });
}
