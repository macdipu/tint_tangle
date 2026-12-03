import 'package:tint_engine/src/generator/level_params.dart';
import 'package:tint_engine/src/generator/seeded_rng.dart';
import 'package:tint_engine/src/model/bottle.dart';
import 'package:tint_engine/src/model/level_state.dart';
import 'package:tint_engine/src/solver/solver.dart';

class GeneratedLevel {
  const GeneratedLevel({
    required this.state,
    required this.seed,
    required this.attempts,
    required this.solutionLength,
  });

  final LevelState state;
  final int seed;

  /// How many random layouts were tried before one passed validation.
  final int attempts;

  /// Length of the solution the solver found (a proof the level is solvable).
  final int solutionLength;
}

/// Builds solvable levels deterministically from a seed.
///
/// Method: shuffle all layers into full bottles plus empty bottles, reject
/// layouts with a bottle already solved, and keep only layouts the solver
/// can solve. The same seed always yields the same level on every device.
///
/// With 2 or more empty bottles nearly every layout is solvable. With only 1
/// empty bottle most layouts are not (about 6% at 7 colors, 0.3% at 10), so
/// many attempts may be needed. Rejected layouts are cheap (about 1 ms), but
/// use the offline level tool, not runtime, for 1-empty levels.
class LevelGenerator {
  const LevelGenerator({
    this.solver = const Solver(maxNodes: 60000),
    this.maxAttempts = 20000,
  });

  final Solver solver;
  final int maxAttempts;

  GeneratedLevel generate(LevelParams params, int seed) {
    final rng = SeededRng(seed);
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      final state = _randomLayout(params, rng);
      if (state.bottles.any((b) => b.isSolved && !b.isEmpty)) continue;
      final result = solver.solve(state);
      if (!result.isSolved) continue;
      return GeneratedLevel(
        state: state,
        seed: seed,
        attempts: attempt,
        solutionLength: result.solutionLength,
      );
    }
    throw StateError(
      'No solvable level for $params with seed $seed '
      'after $maxAttempts attempts',
    );
  }

  static LevelState _randomLayout(LevelParams params, SeededRng rng) {
    final layers = <int>[
      for (var c = 0; c < params.colors; c++)
        ...List.filled(params.capacity, c),
    ];
    rng.shuffle(layers);
    final bottles = <Bottle>[
      for (var b = 0; b < params.colors; b++)
        Bottle(
          layers.sublist(b * params.capacity, (b + 1) * params.capacity),
          capacity: params.capacity,
        ),
      for (var e = 0; e < params.emptyBottles; e++)
        Bottle(const [], capacity: params.capacity),
    ];
    return LevelState(bottles);
  }
}
