import 'package:tint_engine/src/generator/seeded_rng.dart';
import 'package:tint_engine/src/model/bottle.dart';
import 'package:tint_engine/src/model/level_state.dart';
import 'package:tint_engine/src/scoring/opening_check.dart';
import 'package:tint_engine/src/solver/solver.dart';

/// Reshapes a layout until its opening has no traps.
///
/// From about 10 colours, almost every random layout lets a player lose
/// within 3 moves (measured: 20-25% of those positions are provably lost
/// at 12 colours, and 160 seeds per level found no safe one). Instead of
/// sampling more seeds, this swaps single layers between bottles and keeps a
/// swap only when it does not add traps (hill climbing with sideways steps).
/// Swaps keep the colour counts, bottle count and capacity, so the level
/// keeps the size the curve asked for.
class OpeningRepair {
  const OpeningRepair({
    this.opening = const OpeningCheck(),
    this.solver = const Solver(maxNodes: 60000),
    this.maxSteps = 1500,
  });

  final OpeningCheck opening;
  final Solver solver;

  /// Swap attempts before giving up.
  final int maxSteps;

  /// A layout reachable from [start] by layer swaps with no trap within
  /// [depth] moves, or null when none was found in [maxSteps] swaps.
  /// The same [start] and [seed] always give the same result.
  LevelState? repair(LevelState start, {required int seed, int depth = 3}) {
    final rng = SeededRng(seed);
    final full = [
      for (var i = 0; i < start.bottleCount; i++)
        if (!start.bottles[i].isEmpty) i,
    ];
    var best = start;
    var cost = _cost(best, depth);
    for (var step = 0; step < maxSteps && cost > 0; step++) {
      final a = full[rng.nextInt(full.length)];
      final b = full[rng.nextInt(full.length)];
      final ba = best.bottles[a];
      final bb = best.bottles[b];
      final ia = rng.nextInt(ba.length);
      final ib = rng.nextInt(bb.length);
      if (a == b || ba.layers[ia] == bb.layers[ib]) continue;

      final la = [...ba.layers];
      final lb = [...bb.layers];
      la[ia] = bb.layers[ib];
      lb[ib] = ba.layers[ia];
      final next = best.replaceTwo(
        a,
        Bottle(la, capacity: ba.capacity),
        b,
        Bottle(lb, capacity: bb.capacity),
      );
      // A bottle that starts solved is a free move, not a level.
      if (next.bottles.any((x) => x.isSolved && !x.isEmpty)) continue;
      if (!solver.solve(next).isSolved) continue;

      final nextCost = _cost(next, depth);
      // Equal cost is accepted too, so the search can cross plateaus.
      if (nextCost <= cost) {
        best = next;
        cost = nextCost;
      }
    }
    return cost == 0 ? best : null;
  }

  /// Weighted trap count: a fatal first move is far worse than a trap a
  /// player walks into on move 3.
  int _cost(LevelState state, int depth) {
    final traps = opening.inspect(state, depth: depth).traps;
    var cost = 0;
    var weight = 1;
    for (var d = traps.length - 1; d >= 0; d--) {
      cost += traps[d] * weight;
      weight *= 10;
    }
    return cost;
  }
}
