import 'package:test/test.dart';
import 'package:tint_engine/tint_engine.dart';

LevelState replay(LevelState start, List<Move> moves) {
  var s = start;
  for (final m in moves) {
    final r = PourRules.pour(s, m.from, m.to);
    expect(r, isNotNull, reason: 'solution move $m must be legal');
    s = r!.state;
  }
  return s;
}

void main() {
  const solver = Solver();

  group('Solver', () {
    test('already-won level needs zero moves', () {
      final s = LevelState.fromLayers(const [
        [1, 1, 1, 1],
        [],
      ]);
      final r = solver.solve(s);
      expect(r.isSolved, isTrue);
      expect(r.moves, isEmpty);
    });

    test('solves a tiny puzzle and the solution replays to a win', () {
      final s = LevelState.fromLayers(const [
        [1, 1, 2, 2],
        [2, 2, 1, 1],
        [],
      ]);
      final r = solver.solve(s);
      expect(r.status, SolveStatus.solved);
      expect(r.solutionLength, greaterThan(0));
      expect(replay(s, r.moves).isWon, isTrue);
    });

    test('detects an unsolvable level by exhausting the search', () {
      final s = LevelState.fromLayers(const [
        [1, 2, 1, 2],
        [2, 1, 2, 1],
      ]);
      final r = solver.solve(s);
      expect(r.status, SolveStatus.unsolvable);
      expect(r.moves, isEmpty);
    });

    test('reports unknown when the node limit is hit', () {
      final s = LevelState.fromLayers(const [
        [1, 2, 3, 4],
        [4, 3, 2, 1],
        [2, 4, 1, 3],
        [3, 1, 4, 2],
        [],
        [],
      ]);
      final r = const Solver(maxNodes: 1).solve(s);
      expect(r.status, SolveStatus.unknown);
    });

    test('hint returns a legal first move of a real solution', () {
      final s = LevelState.fromLayers(const [
        [1, 2, 1, 2],
        [2, 1, 2, 1],
        [],
      ]);
      final hint = solver.hint(s);
      expect(hint, isNotNull);
      expect(PourRules.canPour(s, hint!.from, hint.to), isTrue);
      final next = PourRules.pour(s, hint.from, hint.to)!.state;
      expect(solver.solve(next).isSolved, isTrue);
    });

    test('hint is null when already won', () {
      final s = LevelState.fromLayers(const [
        [1, 1, 1, 1],
      ]);
      expect(solver.hint(s), isNull);
    });

    test('heuristic is zero for a solved layout', () {
      final s = LevelState.fromLayers(const [
        [1, 1, 1, 1],
        [2, 2, 2, 2],
        [],
      ]);
      expect(Solver.heuristic(s), 0);
    });

    test('extra bottle never makes a solvable level unsolvable', () {
      final s = LevelState.fromLayers(const [
        [1, 2, 1, 2],
        [2, 1, 2, 1],
      ]);
      expect(solver.solve(s).isSolved, isFalse);
      expect(solver.solve(s.withExtraBottle()).isSolved, isTrue);
    });
  });
}
