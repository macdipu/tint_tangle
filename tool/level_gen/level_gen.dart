// Generates assets/levels/levels.json (levels 1-300) offline.
//
// Deterministic: candidate k of level N uses seed N * 1000 + k, so the same
// code always writes the same file. Several candidates are generated and
// scored; the slot in the 10-level sawtooth (LEVEL_PLAN) decides which
// difficulty rank is picked: breathers easy, boss levels hardest.
// Levels with a single empty bottle are too slow to find at runtime
// (SRS 5.4), which is why packs exist.
import 'dart:convert';
import 'dart:io';

import 'package:tint_engine/tint_engine.dart';

const levelCount = 300;
const candidatesPerLevel = 6;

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

void main(List<String> args) {
  final count = args.isNotEmpty ? int.parse(args.first) : levelCount;
  const generator = LevelGenerator(maxAttempts: 200000);
  const analyzer = LevelAnalyzer();
  final levels = <Map<String, Object>>[];
  final watch = Stopwatch()..start();

  for (var n = 1; n <= count; n++) {
    final params = LevelCurve.paramsFor(n);
    final candidates = <({GeneratedLevel level, double score})>[];
    for (var k = 0; k < candidatesPerLevel; k++) {
      final level = generator.generate(params, n * 1000 + k);
      final analysis = analyzer.analyze(level.state, seed: n);
      candidates.add((level: level, score: analysis.score));
    }
    candidates.sort((a, b) => a.score.compareTo(b.score));
    final pick = (targetRank(n) * (candidates.length - 1)).round();
    final chosen = candidates[pick];

    levels.add({
      'n': n,
      'par': chosen.level.solutionLength,
      'score': double.parse(chosen.score.toStringAsFixed(1)),
      'bottles': [for (final b in chosen.level.state.bottles) b.layers],
    });
    if (n % 10 == 0) {
      stdout.writeln(
        'level $n ($params) par ${chosen.level.solutionLength} '
        'score ${chosen.score.toStringAsFixed(1)} '
        '[${watch.elapsed.inSeconds}s]',
      );
    }
  }

  final file = File('assets/levels/levels.json')
    ..createSync(recursive: true)
    ..writeAsStringSync(
      const JsonEncoder().convert({'version': 1, 'levels': levels}),
    );
  stdout.writeln('Wrote ${file.path} (${file.lengthSync() ~/ 1024} KB)');
}
