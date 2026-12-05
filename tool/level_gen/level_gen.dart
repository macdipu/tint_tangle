// Generates assets/levels/levels.json (levels 1-300) offline.
//
// Deterministic: candidate k of level N uses seed N * 1000 + k, so the same
// code always writes the same file.
//
// Per level:
// 1. Levels 1-2 are hand-made (TutorialLevels).
// 2. Candidates must pass the opening check (LEVEL_PLAN 5.1): no losing
//    position within 3 moves on early, breather, normal and medium levels;
//    hard levels may hide traps from move 2 on, never on move 1.
// 3. Passing candidates are scored (exact par, opening trap share, dead-end
//    rate) and the 10-level sawtooth slot picks a difficulty rank:
//    breathers easiest, bosses hardest.
// 4. Par is the exact minimum when the optimal search finishes.
// 5. From level 101, medium-or-harder levels lock one filled bottle
//    (LockedBottles) when a lock keeps them solvable; par is re-measured.
//    `--locks` adds locks to the existing pack without rebuilding it.
//    From level 151 normal-slot levels shrink one empty bottle to 3 layers
//    (SmallBottles), the same way; `--small` adds them to the pack.
// 6. From level 41, hidden layers must never force a guess
//    (ForcedGuessCheck, LEVEL_PLAN 5.0.1): when the default covering would,
//    the entry stores another `"cover": [attempt, count]`, with fewer
//    layers only when no full covering is fair. `--covers` recomputes them
//    for the existing pack.
// 7. When no seed passes (common from 10 colours), OpeningRepair swaps
//    layers in a generated layout until its opening is safe.
//
// Levels are independent, so they are built in parallel isolates; the
// result does not depend on the number of workers.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:tint_engine/tint_engine.dart';

const levelCount = 300;

/// Passing candidates ranked per level.
const wantedCandidates = 12;

/// Give up looking for more passing candidates after this many seeds.
const maxSeeds = 160;

/// Layouts to try reshaping when no seed passes the opening check.
const maxRepairs = 3;

/// Fraction of the difficulty ranking to pick (0 easiest, 1 hardest).
double targetRank(int level) {
  // Onboarding stays smooth: no spikes in levels 1-20.
  if (level <= 20) return 0.3;
  return switch (LevelCurve.slotFor(level)) {
    LevelSlot.breather => 0.0,
    LevelSlot.normal => 0.4,
    LevelSlot.medium => 0.6,
    LevelSlot.mediumHard => 0.8,
    LevelSlot.hard => 0.95,
    LevelSlot.boss => 1.0,
  };
}

/// Moves that must be free of traps for [level].
int safeDepth(int level) {
  if (level <= 20) return 3;
  return switch (LevelCurve.slotFor(level)) {
    LevelSlot.hard || LevelSlot.mediumHard || LevelSlot.boss => 1,
    _ => 3,
  };
}

typedef Candidate = ({LevelState state, LevelAnalysis analysis});

/// Lock choices tried per level before it stays open.
const maxLockTries = 16;

/// Locks one bottle of [n]'s chosen layout (LockedBottles), or null when no
/// tried lock keeps the level solvable with a safe opening.
Candidate? lockLevel(int n, LevelState state) {
  if (!LockedBottles.wanted(n) || state.hasLocks) return null;
  const analyzer = LevelAnalyzer();
  const opening = OpeningCheck();
  for (final c in LockedBottles.candidates(state, n).take(maxLockTries)) {
    final locked = LockedBottles.apply(state, c.bottle, c.key);
    if (!opening.isSafe(locked, depth: safeDepth(n))) continue;
    final a = analyzer.analyze(locked, seed: n);
    if (a.solvable) return (state: locked, analysis: a);
  }
  stderr.writeln('level $n: no safe lock, left open');
  return null;
}

/// Shrinks one empty bottle of [n]'s layout (SmallBottles), or null when
/// no shrink keeps the level solvable with a safe opening.
Candidate? smallLevel(int n, LevelState state) {
  if (!SmallBottles.wanted(n)) return null;
  if (state.bottles.any((b) => b.capacity < defaultBottleCapacity)) return null;
  const analyzer = LevelAnalyzer();
  const opening = OpeningCheck();
  for (final i in SmallBottles.candidates(state)) {
    final small = SmallBottles.apply(state, i);
    if (!opening.isSafe(small, depth: safeDepth(n))) continue;
    final a = analyzer.analyze(small, seed: n);
    if (a.solvable) return (state: small, analysis: a);
  }
  stderr.writeln('level $n: no safe small bottle, left as is');
  return null;
}

/// Covering spreads tried per layer count before covering fewer layers.
const coverAttempts = 8;

/// `[attempt, count]` for `HiddenLayers.apply` on [n], so its covered
/// layers never force a guess (ForcedGuessCheck, LEVEL_PLAN 5.0.1). Null
/// when the default covering is fair or [n] covers nothing. Tries other
/// spreads of the full count first and covers fewer layers only when none
/// is fair; `[0, 0]` covers nothing.
List<int>? coverFor(int n, LevelState state) {
  final full = HiddenLayers.countFor(n, state);
  if (full == 0) return null;
  const check = ForcedGuessCheck();
  for (var count = full; count > 0; count = count * 3 ~/ 4) {
    for (var at = 0; at < coverAttempts; at++) {
      final covered = HiddenLayers.apply(state, n, attempt: at, count: count);
      if (check.isFair(covered, seed: n)) {
        return at == 0 && count == full ? null : [at, count];
      }
    }
  }
  stderr.writeln('level $n: no fair covering, nothing covered');
  return const [0, 0];
}

Future<void> main(List<String> args) async {
  // `--locks` and `--small` add a mechanic to the bundled pack without
  // rebuilding layouts.
  final pass = args.isEmpty ? null : _passes[args.first];
  if (pass != null) return await _augment(pass);
  if (args.isNotEmpty && args.first == '--covers') return await _covers();
  final count = args.isNotEmpty ? int.parse(args.first) : levelCount;
  final workers = Platform.numberOfProcessors.clamp(1, 8);
  final watch = Stopwatch()..start();

  // Worker w builds levels w+1, w+1+workers, ... so slow late levels spread
  // evenly across workers.
  final parts = await Future.wait([
    for (var w = 0; w < workers; w++)
      Isolate.run(
        () => _buildLevels([for (var n = w + 1; n <= count; n += workers) n]),
      ),
  ]);
  final levels = [for (final part in parts) ...part.levels]
    ..sort((a, b) => (a['n']! as int).compareTo(b['n']! as int));
  final fallbacks = parts.fold(0, (sum, p) => sum + p.fallbacks);
  final repaired = parts.fold(0, (sum, p) => sum + p.repaired);

  final file = File(_packPath)
    ..createSync(recursive: true)
    ..writeAsStringSync(
      const JsonEncoder().convert({'version': 1, 'levels': levels}),
    );
  stdout.writeln(
    'Wrote ${file.path} (${file.lengthSync() ~/ 1024} KB), '
    'repaired: $repaired, fallbacks: $fallbacks, ${watch.elapsed.inSeconds}s',
  );
}

const _packPath = 'assets/levels/levels.json';

/// A post pass over the bundled pack: adds one mechanic to the levels that
/// want it, keeping layouts, and writes the pack back.
typedef Pass = ({
  String name,
  bool Function(int n) wanted,
  Candidate? Function(int n, LevelState state) apply,
});

const _passes = <String, Pass>{
  '--locks': (name: 'Locked', wanted: LockedBottles.wanted, apply: lockLevel),
  '--small': (name: 'Shrank', wanted: SmallBottles.wanted, apply: smallLevel),
};

/// A pack entry back to a board, with its lock and small bottles.
LevelState _parse(Map<String, dynamic> e) {
  final lock = e['lock'] as List<dynamic>?;
  final small = e['small'] as List<dynamic>? ?? const [];
  return LevelState.fromLayers(
    [
      for (final b in e['bottles'] as List<dynamic>)
        (b as List<dynamic>).cast<int>(),
    ],
    locks: lock == null ? const {} : {lock[0] as int: lock[1] as int},
    capacities: {for (final i in small) i as int: SmallBottles.capacity},
  );
}

Future<void> _augment(Pass pass) async {
  final watch = Stopwatch()..start();
  final file = File(_packPath);
  final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final entries = [
    for (final e in json['levels'] as List<dynamic>) e as Map<String, dynamic>,
  ];
  final workers = Platform.numberOfProcessors.clamp(1, 8);
  final todo = [
    for (final e in entries)
      if (pass.wanted(e['n'] as int)) e,
  ];
  final parts = await Future.wait([
    for (var w = 0; w < workers; w++)
      Isolate.run(() {
        final out = <int, Map<String, Object>>{};
        for (var i = w; i < todo.length; i += workers) {
          final n = todo[i]['n'] as int;
          final done = pass.apply(n, _parse(todo[i]));
          if (done != null) out[n] = _entry(n, done.state, done.analysis);
        }
        return out;
      }),
  ]);
  final changed = {for (final p in parts) ...p};
  final levels = [for (final e in entries) changed[e['n'] as int] ?? e];
  file.writeAsStringSync(
    const JsonEncoder().convert({'version': 1, 'levels': levels}),
  );
  stdout.writeln(
    '${pass.name} ${changed.length} of ${todo.length} levels, '
    '${watch.elapsed.inSeconds}s',
  );
}

/// Recomputes every level's `cover` in the bundled pack, keeping layouts.
Future<void> _covers() async {
  final watch = Stopwatch()..start();
  final file = File(_packPath);
  final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final entries = [
    for (final e in json['levels'] as List<dynamic>) e as Map<String, dynamic>,
  ];
  final workers = Platform.numberOfProcessors.clamp(1, 8);
  final parts = await Future.wait([
    for (var w = 0; w < workers; w++)
      Isolate.run(() {
        final out = <int, List<int>?>{};
        for (var i = w; i < entries.length; i += workers) {
          final n = entries[i]['n'] as int;
          out[n] = coverFor(n, _parse(entries[i]));
        }
        return out;
      }),
  ]);
  final covers = {for (final p in parts) ...p};
  for (final e in entries) {
    final cover = covers[e['n'] as int];
    if (cover == null) {
      e.remove('cover');
    } else {
      e['cover'] = cover;
    }
  }
  file.writeAsStringSync(
    const JsonEncoder().convert({'version': 1, 'levels': entries}),
  );
  final changed = covers.values.whereType<List<int>>();
  stdout.writeln(
    'Covers: ${changed.length} levels changed, '
    '${changed.where((c) => c[1] == 0).length} uncovered, '
    '${watch.elapsed.inSeconds}s',
  );
}

({List<Map<String, Object>> levels, int fallbacks, int repaired}) _buildLevels(
  List<int> numbers,
) {
  const generator = LevelGenerator(maxAttempts: 200000);
  const analyzer = LevelAnalyzer();
  const opening = OpeningCheck();
  const repairer = OpeningRepair();
  final levels = <Map<String, Object>>[];
  var fallbacks = 0;
  var repaired = 0;

  for (final n in numbers) {
    final tutorial = TutorialLevels.board(n);
    if (tutorial != null) {
      final a = analyzer.analyze(tutorial, seed: n);
      levels.add(_entry(n, tutorial, a));
      continue;
    }

    final params = LevelCurve.paramsFor(n);
    final depth = safeDepth(n);
    final passing = <Candidate>[];
    Candidate? safest;
    for (var k = 0; k < maxSeeds && passing.length < wantedCandidates; k++) {
      final state = generator.generate(params, n * 1000 + k).state;
      if (!opening.isSafe(state, depth: depth)) {
        // Keep one rejected layout in case nothing passes.
        if (safest == null && opening.isSafe(state, depth: 1)) {
          safest = (state: state, analysis: analyzer.analyze(state, seed: n));
        }
        continue;
      }
      passing.add((state: state, analysis: analyzer.analyze(state, seed: n)));
    }

    // No random seed passed (common from 10 colours): reshape layouts by
    // swapping layers until the opening is safe.
    for (var k = 0; k < maxRepairs && passing.isEmpty; k++) {
      final start = generator.generate(params, n * 1000 + k).state;
      final fixed = repairer.repair(start, seed: n * 1000 + k, depth: depth);
      if (fixed != null) {
        repaired++;
        passing.add((state: fixed, analysis: analyzer.analyze(fixed, seed: n)));
      }
    }

    final Candidate chosen;
    if (passing.isEmpty) {
      fallbacks++;
      stderr.writeln('level $n: no candidate safe to depth $depth');
      chosen =
          safest ??
          (() {
            final s = generator.generate(params, n * 1000).state;
            return (state: s, analysis: analyzer.analyze(s, seed: n));
          })();
    } else {
      passing.sort((a, b) => a.analysis.score.compareTo(b.analysis.score));
      chosen = passing[(targetRank(n) * (passing.length - 1)).round()];
    }
    final locked = lockLevel(n, chosen.state) ?? chosen;
    final kept = smallLevel(n, locked.state) ?? locked;
    levels.add(_entry(n, kept.state, kept.analysis));

    if (n % 10 == 0) {
      final a = chosen.analysis;
      stdout.writeln(
        'level $n ($params) par ${a.par} '
        'score ${a.score.toStringAsFixed(1)} '
        'traps ${a.trapShare.toStringAsFixed(2)} '
        'candidates ${passing.length}',
      );
    }
  }
  return (levels: levels, fallbacks: fallbacks, repaired: repaired);
}

Map<String, Object> _entry(int n, LevelState state, LevelAnalysis a) => {
  'n': n,
  'par': a.par,
  'score': double.parse(a.score.toStringAsFixed(1)),
  'bottles': [for (final b in state.bottles) b.layers],
  // [bottle index, key color] of the locked bottle (LockedBottles).
  for (var i = 0; i < state.bottleCount; i++)
    if (state.bottles[i].lock != null) 'lock': [i, state.bottles[i].lock!],
  // Indexes of small bottles (SmallBottles).
  if (state.bottles.any((b) => b.capacity < defaultBottleCapacity))
    'small': [
      for (var i = 0; i < state.bottleCount; i++)
        if (state.bottles[i].capacity < defaultBottleCapacity) i,
    ],
  // [attempt, count] for HiddenLayers.apply when the default would force
  // a guess.
  'cover': ?coverFor(n, state),
};
