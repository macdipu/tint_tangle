import 'package:test/test.dart';
import 'package:tint_engine/tint_engine.dart';

void main() {
  group('ForcedGuessCheck', () {
    const check = ForcedGuessCheck();

    test('a board with nothing covered has nothing to guess', () {
      final board = const LevelGenerator().generate(
        LevelCurve.paramsFor(30),
        30,
      );
      final report = check.inspect(board.state);
      expect(report.isFair, isTrue);
      expect(report.segments, 0);
      expect(report.worlds, 0);
    });

    test('an unsolvable board is not fair', () {
      final board = LevelState.fromLayers(const [
        [0, 1, 0, 1],
        [1, 0, 1, 0],
      ]);
      final report = check.inspect(
        LevelState([for (final b in board.bottles) b.withHidden(2)]),
      );
      expect(report.solved, isFalse);
      expect(report.isFair, isFalse);
    });

    test('reveals that are safe in every coloring pass', () {
      // Two colors, two empties: any reveal leaves plenty of room.
      final board = LevelState.fromLayers(const [
        [0, 1, 0, 1],
        [1, 0, 1, 0],
        [],
        [],
      ]);
      final covered = LevelState([
        for (final b in board.bottles) b.withHidden(2),
      ]);
      final report = check.inspect(covered);
      expect(report.isFair, isTrue);
      expect(report.segments, greaterThan(0));
      expect(report.line, isNotEmpty);
    });

    // A late position with one empty bottle: every reveal has to commit
    // the empty bottle, and in some colorings that loses the level.
    final tight = LevelState([
      Bottle(const [3, 5, 2, 1], hidden: 1),
      Bottle(const [4, 2, 5, 0], hidden: 1),
      Bottle(const [3, 4, 8, 0]),
      Bottle(const [7, 7], hidden: 1),
      Bottle(const [4, 2, 5, 2], hidden: 1),
      Bottle(const [3, 6, 5, 4]),
      Bottle(const [7, 1, 0, 8]),
      Bottle(const [6, 3, 1, 1]),
      Bottle(const [8, 0, 8, 7]),
      Bottle(const [6, 6]),
      Bottle(const []),
    ]);

    test('flags a reveal that needs a guess', () {
      final report = check.inspect(tight, seed: 55);
      expect(report.solved, isTrue);
      expect(report.isFair, isFalse);
      expect(report.risky, greaterThan(0));
      expect(report.firstRiskyMove, 0);
    });

    test('the same position uncovered is fair', () {
      final open = LevelState([for (final b in tight.bottles) b.withHidden(0)]);
      expect(check.isFair(open), isTrue);
    });

    test('is deterministic for a seed', () {
      final a = check.inspect(tight, seed: 3);
      final b = check.inspect(tight, seed: 3);
      expect(a.risky, b.risky);
      expect(a.worlds, b.worlds);
      expect(a.line, b.line);
    });
  });
}
