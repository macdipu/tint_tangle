import 'package:equatable/equatable.dart';
import 'package:tint_engine/src/generator/seeded_rng.dart';
import 'package:tint_engine/src/model/level_state.dart';
import 'package:tint_engine/src/rules/pour_rules.dart';
import 'package:tint_engine/src/scoring/opening_check.dart';
import 'package:tint_engine/src/solver/solver.dart';

/// Difficulty measurements for one level (LEVEL_PLAN section 2 and 5.2).
class LevelAnalysis extends Equatable {
  const LevelAnalysis({
    required this.solvable,
    required this.solutionLength,
    required this.par,
    required this.trapShare,
    required this.firstTrapDepth,
    required this.deadEndRate,
    required this.avgBranching,
    required this.score,
  });

  /// Solver found a solution.
  final bool solvable;

  /// Moves in the found solution (upper bound on optimal).
  final int solutionLength;

  /// Fewest moves that win: exact when the optimal search finished within
  /// its budget, otherwise [solutionLength].
  final int par;

  /// Share of positions within 3 moves from which the level is lost, 0 to 1.
  final double trapShare;

  /// Depth of the shallowest losing position, or null when the first 3
  /// moves cannot lose the level.
  final int? firstTrapDepth;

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
    par,
    trapShare,
    firstTrapDepth,
    deadEndRate,
    avgBranching,
    score,
  ];
}

/// Scores levels so the level tool can pick ones that fit a difficulty slot.
///
/// Random playouts lose almost every level past about 8 colours, so the
/// dead-end rate stops telling levels apart there; the opening trap share
/// (how many early positions are already lost) keeps separating them.
/// The weights are starting values; tune them with playtest data.
class LevelAnalyzer {
  const LevelAnalyzer({
    this.solver = const Solver(maxNodes: 60000),
    this.exactSolver = const Solver(weight: 1, maxNodes: 300000),
    this.opening = const OpeningCheck(),
    this.playouts = 48,
  });

  static const lengthWeight = 1.0;
  static const deadEndWeight = 30.0;
  static const trapWeight = 40.0;
  static const branchingWeight = 1.5;

  final Solver solver;

  /// Optimal search used for par (weight 1 with an admissible heuristic).
  final Solver exactSolver;
  final OpeningCheck opening;
  final int playouts;

  LevelAnalysis analyze(LevelState state, {int seed = 1}) {
    final result = solver.solve(state);
    if (!result.isSolved) {
      return const LevelAnalysis(
        solvable: false,
        solutionLength: 0,
        par: 0,
        trapShare: 1,
        firstTrapDepth: 0,
        deadEndRate: 1,
        avgBranching: 0,
        score: 0,
      );
    }

    final exact = exactSolver.solve(state);
    final par = exact.isSolved && exact.solutionLength < result.solutionLength
        ? exact.solutionLength
        : result.solutionLength;
    final traps = opening.inspect(state);
    final avgBranching = _averageBranching(state, result);
    final deadEndRate = _deadEndRate(state, result.solutionLength, seed);
    final score =
        lengthWeight * par +
        deadEndWeight * deadEndRate +
        trapWeight * traps.trapShare -
        branchingWeight * avgBranching;

    return LevelAnalysis(
      solvable: true,
      solutionLength: result.solutionLength,
      par: par,
      trapShare: traps.trapShare,
      firstTrapDepth: traps.firstTrapDepth,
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
