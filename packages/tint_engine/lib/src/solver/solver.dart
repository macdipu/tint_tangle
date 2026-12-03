import 'package:collection/collection.dart';
import 'package:tint_engine/src/model/level_state.dart';
import 'package:tint_engine/src/model/move.dart';
import 'package:tint_engine/src/rules/pour_rules.dart';

enum SolveStatus {
  /// A solution was found.
  solved,

  /// The whole reachable space was searched and no solution exists.
  unsolvable,

  /// The node limit was hit before an answer was found.
  unknown,
}

class SolveResult {
  const SolveResult({
    required this.status,
    required this.moves,
    required this.nodesExpanded,
  });

  final SolveStatus status;

  /// Solution path from the start state; empty unless [status] is solved.
  final List<Move> moves;
  final int nodesExpanded;

  bool get isSolved => status == SolveStatus.solved;

  /// Length of the found solution. An upper bound on the optimal length,
  /// because the search is weighted A* and favors speed over optimality.
  int get solutionLength => moves.length;
}

class _Node {
  _Node(this.state, this.g, this.h, this.parent, this.move, this.id);

  final LevelState state;
  final int g;
  final int h;
  final _Node? parent;
  final Move? move;
  final int id;
}

/// Weighted A* solver over canonical states.
///
/// [weight] above 1 trades optimal length for speed. [maxNodes] bounds the
/// work so a hard or unsolvable level cannot freeze the app.
class Solver {
  const Solver({this.weight = 2, this.maxNodes = 100000});

  final int weight;
  final int maxNodes;

  /// Estimate of moves left: every unsettled run above a bottle's uniform
  /// base must be moved at least once.
  static int heuristic(LevelState state) {
    var h = 0;
    for (final bottle in state.bottles) {
      if (bottle.isEmpty) continue;
      final layers = bottle.layers;
      final base = layers.first;
      var i = 0;
      while (i < layers.length && layers[i] == base) {
        i++;
      }
      int? previous;
      for (var k = i; k < layers.length; k++) {
        if (layers[k] != previous) {
          h++;
          previous = layers[k];
        }
      }
    }
    return h;
  }

  SolveResult solve(LevelState start) {
    if (start.isWon) {
      return const SolveResult(
        status: SolveStatus.solved,
        moves: [],
        nodesExpanded: 0,
      );
    }

    var nextId = 0;
    final open = PriorityQueue<_Node>((a, b) {
      final fa = a.g + weight * a.h;
      final fb = b.g + weight * b.h;
      if (fa != fb) return fa.compareTo(fb);
      if (a.h != b.h) return a.h.compareTo(b.h);
      return a.id.compareTo(b.id);
    });
    final bestG = <String, int>{};

    final root = _Node(start, 0, heuristic(start), null, null, nextId++);
    open.add(root);
    bestG[start.canonicalKey] = 0;

    var expanded = 0;
    while (open.isNotEmpty) {
      final node = open.removeFirst();
      if (bestG[node.state.canonicalKey]! < node.g) continue;
      if (node.state.isWon) {
        return SolveResult(
          status: SolveStatus.solved,
          moves: _path(node),
          nodesExpanded: expanded,
        );
      }
      if (expanded >= maxNodes) {
        return SolveResult(
          status: SolveStatus.unknown,
          moves: const [],
          nodesExpanded: expanded,
        );
      }
      expanded++;

      for (final move in PourRules.legalMoves(
        node.state,
        prunePointless: true,
      )) {
        final result = PourRules.pour(node.state, move.from, move.to)!;
        final key = result.state.canonicalKey;
        final g = node.g + 1;
        final known = bestG[key];
        if (known != null && known <= g) continue;
        bestG[key] = g;
        open.add(
          _Node(
            result.state,
            g,
            heuristic(result.state),
            node,
            result.move,
            nextId++,
          ),
        );
      }
    }

    return SolveResult(
      status: SolveStatus.unsolvable,
      moves: const [],
      nodesExpanded: expanded,
    );
  }

  /// First move of a solution from [state], or null when there is none
  /// (already won, unsolvable, or search limit reached).
  Move? hint(LevelState state) {
    final result = solve(state);
    return result.isSolved && result.moves.isNotEmpty
        ? result.moves.first
        : null;
  }

  static List<Move> _path(_Node end) {
    final moves = <Move>[];
    for (_Node? n = end; n != null && n.move != null; n = n.parent) {
      moves.add(n.move!);
    }
    return moves.reversed.toList();
  }
}
