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
// 5. When no seed passes (common from 10 colours), OpeningRepair swaps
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

Future<void> main(List<String> args) async {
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

  final file = File('assets/levels/levels.json')
    ..createSync(recursive: true)
    ..writeAsStringSync(
      const JsonEncoder().convert({'version': 1, 'levels': levels}),
    );
  stdout.writeln(
    'Wrote ${file.path} (${file.lengthSync() ~/ 1024} KB), '
    'repaired: $repaired, fallbacks: $fallbacks, ${watch.elapsed.inSeconds}s',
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
    levels.add(_entry(n, chosen.state, chosen.analysis));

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
};
