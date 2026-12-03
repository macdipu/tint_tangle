import 'package:equatable/equatable.dart';
import 'package:tint_engine/src/generator/seeded_rng.dart';
import 'package:tint_engine/src/model/level_state.dart';
import 'package:tint_engine/src/rules/pour_rules.dart';
import 'package:tint_engine/src/solver/solver.dart';

/// Difficulty measurements for one level (LEVEL_PLAN section 2 and 5.2).
class LevelAnalysis extends Equatable {
  const LevelAnalysis({
    required this.solvable,
    required this.solutionLength,
    required this.deadEndRate,
    required this.avgBranching,
    required this.score,
  });

  /// Solver found a solution.
  final bool solvable;

  /// Moves in the found solution (upper bound on optimal).
  final int solutionLength;

  /// Share of random playouts that never won (stuck or gave up), 0 to 1.
  final double deadEndRate;

  /// Average legal moves per position along the solution path.
  final double avgBranching;

  /// Single difficulty number. Higher is harder.
  final double score;

  @override
  List<Object?> get props => [
    solvable,
    solutionLength,
    deadEndRate,
    avgBranching,
    score,
  ];
}

/// Scores levels so the level tool can pick ones that fit a difficulty slot.
///
/// The weights are starting values; tune them with playtest data.
class LevelAnalyzer {
  const LevelAnalyzer({
    this.solver = const Solver(maxNodes: 60000),
    this.playouts = 48,
  });

  static const lengthWeight = 1.0;
  static const deadEndWeight = 30.0;
  static const branchingWeight = 1.5;

  final Solver solver;
  final int playouts;

  LevelAnalysis analyze(LevelState state, {int seed = 1}) {
    final result = solver.solve(state);
    if (!result.isSolved) {
      return const LevelAnalysis(
        solvable: false,
        solutionLength: 0,
        deadEndRate: 1,
        avgBranching: 0,
        score: 0,
      );
    }

    final avgBranching = _averageBranching(state, result);
    final deadEndRate = _deadEndRate(state, result.solutionLength, seed);
    final score =
        lengthWeight * result.solutionLength +
        deadEndWeight * deadEndRate -
        branchingWeight * avgBranching;

    return LevelAnalysis(
      solvable: true,
      solutionLength: result.solutionLength,
      deadEndRate: deadEndRate,
      avgBranching: avgBranching,
      score: score < 0 ? 0 : score,
    );
  }

  double _averageBranching(LevelState start, SolveResult result) {
    if (result.moves.isEmpty) return 0;
    var state = start;
    var total = 0;
    for (final move in result.moves) {
      total += PourRules.legalMoves(state, prunePointless: true).length;
      state = PourRules.pour(state, move.from, move.to)!.state;
    }
    return total / result.moves.length;
  }

  double _deadEndRate(LevelState start, int solutionLength, int seed) {
    final rng = SeededRng(seed);
    final maxSteps = solutionLength * 3 < 40 ? 40 : solutionLength * 3;
    var failed = 0;
    for (var p = 0; p < playouts; p++) {
      var state = start;
      var won = state.isWon;
      for (var step = 0; step < maxSteps && !won; step++) {
        final moves = PourRules.legalMoves(state, prunePointless: true);
        if (moves.isEmpty) break;
        final move = moves[rng.nextInt(moves.length)];
        state = PourRules.pour(state, move.from, move.to)!.state;
        won = state.isWon;
      }
      if (!won) failed++;
    }
    return failed / playouts;
  }
}
