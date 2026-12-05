import 'dart:math' as math;

import 'package:tint_engine/src/model/bottle.dart';
import 'package:tint_engine/src/model/level_state.dart';
import 'package:tint_engine/src/model/move.dart';

/// Result of a successful pour.
class PourResult {
  const PourResult(this.state, this.move);

  final LevelState state;
  final Move move;
}

/// The pour rules from SRS section 5.2. Pure functions, no side effects.
abstract final class PourRules {
  /// Whether pouring bottle [from] into bottle [to] is allowed.
  static bool canPour(LevelState state, int from, int to) {
    if (from == to) return false;
    if (from < 0 || to < 0) return false;
    if (from >= state.bottleCount || to >= state.bottleCount) return false;
    if (state.isLocked(from) || state.isLocked(to)) return false;
    final src = state.bottles[from];
    final dst = state.bottles[to];
    if (src.isEmpty || dst.isFull) return false;
    return dst.isEmpty || dst.topColor == src.topColor;
  }

  /// Layers that would move: the whole top run, limited by free space.
  static int pourCount(Bottle src, Bottle dst) {
    return math.min(src.topRunLength, dst.freeSpace);
  }

  /// Applies a pour, or returns null when it is not allowed.
  static PourResult? pour(LevelState state, int from, int to) {
    if (!canPour(state, from, to)) return null;
    final src = state.bottles[from];
    final dst = state.bottles[to];
    final count = pourCount(src, dst);
    final color = src.topColor!;
    final next = state.replaceTwo(
      from,
      src.removeTop(count),
      to,
      dst.addTop(color, count),
    );
    return PourResult(
      next,
      Move(from: from, to: to, count: count, color: color),
    );
  }

  /// Reverses [move]. Only valid on the state the move produced.
  static LevelState undo(LevelState state, Move move) {
    final src = state.bottles[move.from];
    final dst = state.bottles[move.to];
    return state.replaceTwo(
      move.from,
      src.addTop(move.color, move.count),
      move.to,
      dst.removeTop(move.count),
    );
  }

  /// Every allowed pour from this state.
  ///
  /// With [prunePointless], skips moving a single-color bottle into an empty
  /// bottle: the result is the same position with bottles swapped.
  static List<Move> legalMoves(
    LevelState state, {
    bool prunePointless = false,
  }) {
    final moves = <Move>[];
    for (var from = 0; from < state.bottleCount; from++) {
      final src = state.bottles[from];
      if (src.isEmpty) continue;
      for (var to = 0; to < state.bottleCount; to++) {
        if (!canPour(state, from, to)) continue;
        final dst = state.bottles[to];
        if (prunePointless && src.isUniform && dst.isEmpty) continue;
        moves.add(
          Move(
            from: from,
            to: to,
            count: pourCount(src, dst),
            color: src.topColor!,
          ),
        );
      }
    }
    return moves;
  }

  /// No useful move left and the level is not won (FR-41).
  static bool isStuck(LevelState state) {
    return !state.isWon && legalMoves(state, prunePointless: true).isEmpty;
  }
}
