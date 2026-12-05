import 'package:tint_engine/src/generator/seeded_rng.dart';
import 'package:tint_engine/src/model/bottle.dart';
import 'package:tint_engine/src/model/level_state.dart';
import 'package:tint_engine/src/model/move.dart';
import 'package:tint_engine/src/rules/pour_rules.dart';
import 'package:tint_engine/src/solver/solver.dart';

/// What [ForcedGuessCheck] found on one covered board.
class ForcedGuessReport {
  const ForcedGuessReport({
    required this.solved,
    required this.segments,
    required this.worlds,
    required this.risky,
    this.firstRiskyMove,
    this.line = const [],
  });

  /// Whether the real board was solved at all. Without a solution there is
  /// nothing to judge, and the board counts as unfair.
  final bool solved;

  /// Reveals along the line that was checked.
  final int segments;

  /// Other hidden colorings tried, summed over reveals.
  final int worlds;

  /// Reveals with no safe line to them: the player had to guess.
  final int risky;

  /// Moves played before the first guess.
  final int? firstRiskyMove;

  /// The pours the check played, solver line where no safe line was found.
  final List<Move> line;

  /// No guess needed anywhere.
  bool get isFair => solved && risky == 0;
}

/// LEVEL_PLAN 5.0.1 "no forced guessing": with hidden layers, the player
/// must be able to reach every reveal by moves that are safe whatever the
/// covered colors turn out to be.
///
/// From the start, and again after each reveal, the covered colors still
/// unknown are shuffled into other colorings the player cannot tell apart
/// from the real one. Colorings that cannot be won are dropped: the player
/// knows every level is solvable. A line of pours ending in a reveal is safe
/// when, replayed in every remaining coloring and the real one, the level
/// stays winnable. The solver's own line is tried first, then short lines
/// found breadth first. A position the solver cannot settle counts as lost,
/// so the check errs on the side of fairness.
///
/// Colorings are sampled, not all enumerated, and the line search is
/// bounded: a board that fails may still have a fair line, so callers try
/// another covering rather than treat a failure as proof.
class ForcedGuessCheck {
  const ForcedGuessCheck({
    this.solver = const Solver(maxNodes: 20000),
    this.worldsPerSegment = 6,
    this.maxQuietMoves = 5,
    this.maxCandidates = 300,
  });

  final Solver solver;

  /// Other colorings tried per reveal.
  final int worldsPerSegment;

  /// Pours that reveal nothing allowed before a reveal when looking for a
  /// safe line other than the solver's.
  final int maxQuietMoves;

  /// Revealing lines tried per reveal before giving up.
  final int maxCandidates;

  ForcedGuessReport inspect(LevelState start, {int seed = 0}) {
    if (!solver.solve(start).isSolved) {
      return const ForcedGuessReport(
        solved: false,
        segments: 0,
        worlds: 0,
        risky: 0,
      );
    }
    final rng = SeededRng(seed * 31 + 7);
    var state = start;
    final line = <Move>[];
    var segments = 0;
    var worlds = 0;
    var risky = 0;
    int? firstRisky;

    while (!state.isWon && _hasHidden(state)) {
      final plan = solver.solve(state);
      if (!plan.isSolved) break;
      final solverCut = _cutOf(state, plan.moves);
      // The rest of the solution reveals nothing: nothing left to guess.
      if (solverCut == null) break;
      segments++;
      final alive = [
        for (final w in _worlds(state, rng))
          if (solver.solve(w).isSolved) w,
      ];
      worlds += alive.length;
      var cut = _isSafe(alive, solverCut) ? solverCut : null;
      cut ??= _findSafeCut(state, alive);
      if (cut == null) {
        risky++;
        firstRisky ??= line.length;
        // Carry on along the solver's line to judge the later reveals.
        cut = solverCut;
      }
      for (final m in cut) {
        state = PourRules.pour(state, m.from, m.to)!.state;
      }
      line.addAll(cut);
    }

    return ForcedGuessReport(
      solved: true,
      segments: segments,
      worlds: worlds,
      risky: risky,
      firstRiskyMove: firstRisky,
      line: line,
    );
  }

  /// Fair by [inspect].
  bool isFair(LevelState start, {int seed = 0}) =>
      inspect(start, seed: seed).isFair;

  /// Moves of [moves] up to and including the first reveal, or null when
  /// none of them reveals anything.
  static List<Move>? _cutOf(LevelState state, List<Move> moves) {
    var s = state;
    for (var i = 0; i < moves.length; i++) {
      final next = PourRules.pour(s, moves[i].from, moves[i].to)!.state;
      if (_reveals(s, next, moves[i])) return moves.sublist(0, i + 1);
      s = next;
    }
    return null;
  }

  /// The shortest line from [state] that ends in a reveal and keeps the
  /// level winnable on the real board and in every coloring of [alive].
  /// Breadth first over pours that reveal nothing.
  List<Move>? _findSafeCut(LevelState state, List<LevelState> alive) {
    final seen = <String>{state.canonicalKey};
    var frontier = <(LevelState, List<Move>)>[(state, const [])];
    var tried = 0;
    for (var depth = 0; depth <= maxQuietMoves; depth++) {
      final next = <(LevelState, List<Move>)>[];
      for (final (s, path) in frontier) {
        for (final m in PourRules.legalMoves(s, prunePointless: true)) {
          final child = PourRules.pour(s, m.from, m.to)!.state;
          final line = [...path, m];
          if (_reveals(s, child, m)) {
            if (tried++ >= maxCandidates) return null;
            if (!solver.solve(child).isSolved) continue;
            if (_isSafe(alive, line)) return line;
          } else if (seen.add(child.canonicalKey)) {
            next.add((child, line));
          }
        }
      }
      frontier = next;
    }
    return null;
  }

  bool _isSafe(List<LevelState> alive, List<Move> cut) {
    for (final w in alive) {
      if (!_survives(w, cut)) return false;
    }
    return true;
  }

  static bool _hasHidden(LevelState s) => s.bottles.any((b) => b.hidden > 0);

  /// A pour shows something new when a bottle has fewer covered layers
  /// after it: the source uncovered its next layer, or the target was
  /// finished and showed its whole stack.
  static bool _reveals(LevelState before, LevelState after, Move move) =>
      after.bottles[move.from].hidden < before.bottles[move.from].hidden ||
      after.bottles[move.to].hidden < before.bottles[move.to].hidden;

  bool _survives(LevelState world, List<Move> cut) {
    var s = world;
    for (final m in cut) {
      final r = PourRules.pour(s, m.from, m.to);
      if (r == null) return false;
      s = r.state;
    }
    return s.isWon || solver.solve(s).isSolved;
  }

  /// Up to [worldsPerSegment] distinct colorings of [state]'s covered
  /// layers, the real one left out.
  List<LevelState> _worlds(LevelState state, SeededRng rng) {
    final slots = <(int, int)>[
      for (var b = 0; b < state.bottleCount; b++)
        for (var i = 0; i < state.bottles[b].hidden; i++) (b, i),
    ];
    if (slots.length < 2) return const [];
    final colors = [for (final (b, i) in slots) state.bottles[b].layers[i]];
    if (colors.toSet().length < 2) return const [];

    final seen = <String>{state.canonicalKey};
    final out = <LevelState>[];
    // Few covered layers have few colorings; stop before looping forever.
    for (var tries = 0; tries < worldsPerSegment * 4; tries++) {
      if (out.length == worldsPerSegment) break;
      final shuffled = [...colors];
      rng.shuffle(shuffled);
      final layers = [
        for (final b in state.bottles) [...b.layers],
      ];
      for (var k = 0; k < slots.length; k++) {
        layers[slots[k].$1][slots[k].$2] = shuffled[k];
      }
      final world = LevelState([
        for (var b = 0; b < state.bottleCount; b++)
          Bottle(
            layers[b],
            capacity: state.bottles[b].capacity,
            hidden: state.bottles[b].hidden,
            lock: state.bottles[b].lock,
          ),
      ]);
      if (seen.add(world.canonicalKey)) out.add(world);
    }
    return out;
  }
}
