import 'package:tint_engine/src/model/level_state.dart';
import 'package:tint_engine/src/rules/pour_rules.dart';
import 'package:tint_engine/src/solver/solver.dart';

/// Traps found in the first moves of a level, per depth.
class OpeningReport {
  const OpeningReport({required this.checked, required this.traps});

  /// Distinct positions examined at depth 1, 2, 3 ... (index 0 = depth 1).
  final List<int> checked;

  /// Of those, positions from which the level can no longer be won.
  final List<int> traps;

  /// Depth of the shallowest trap, or null when there is none.
  int? get firstTrapDepth {
    for (var d = 0; d < traps.length; d++) {
      if (traps[d] > 0) return d + 1;
    }
    return null;
  }

  /// No trap within [depth] moves.
  bool safeTo(int depth) {
    final first = firstTrapDepth;
    return first == null || first > depth;
  }

  /// Share of examined positions that are traps, 0 to 1. Higher means a
  /// careless player loses the level more often in the opening.
  double get trapShare {
    final total = checked.fold(0, (a, b) => a + b);
    if (total == 0) return 0;
    return traps.fold(0, (a, b) => a + b) / total;
  }
}

/// Looks for unwinnable positions in the opening of a level.
///
/// LEVEL_PLAN: early and normal levels must not let a player lose in the
/// first moves without knowing why, and no level may have a fatal first move.
/// A position the solver cannot settle within its node budget counts as a
/// trap, so the check errs on the side of fairness.
class OpeningCheck {
  const OpeningCheck({this.solver = const Solver(maxNodes: 20000)});

  final Solver solver;

  /// Examines every position reachable within [depth] moves. Traps are not
  /// expanded further (everything after a trap is lost too). With
  /// [stopAtTrap] the search ends at the first trap found.
  OpeningReport inspect(
    LevelState start, {
    int depth = 3,
    bool stopAtTrap = false,
  }) {
    final checked = List.filled(depth, 0);
    final traps = List.filled(depth, 0);
    final seen = <String>{start.canonicalKey};
    var frontier = [start];
    for (var d = 0; d < depth && frontier.isNotEmpty; d++) {
      final next = <LevelState>[];
      for (final state in frontier) {
        for (final move in PourRules.legalMoves(state, prunePointless: true)) {
          final child = PourRules.pour(state, move.from, move.to)!.state;
          if (!seen.add(child.canonicalKey)) continue;
          checked[d]++;
          if (child.isWon) continue;
          if (!solver.solve(child).isSolved) {
            traps[d]++;
            if (stopAtTrap) {
              return OpeningReport(checked: checked, traps: traps);
            }
            continue;
          }
          next.add(child);
        }
      }
      frontier = next;
    }
    return OpeningReport(checked: checked, traps: traps);
  }

  /// True when no position within [depth] moves is a trap.
  bool isSafe(LevelState start, {int depth = 3}) =>
      inspect(start, depth: depth, stopAtTrap: true).safeTo(depth);
}
