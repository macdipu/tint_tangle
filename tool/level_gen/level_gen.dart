// Generates assets/levels/levels.json (levels 1-300) offline.
//
// Deterministic: level N uses seed N and LevelCurve.paramsFor(N), so the same
// code always writes the same file. Levels with a single empty bottle are too
// slow to find at runtime (SRS 5.4), which is why packs exist.
import 'dart:convert';
import 'dart:io';

import 'package:tint_engine/tint_engine.dart';

const levelCount = 300;

void main(List<String> args) {
  final count = args.isNotEmpty ? int.parse(args.first) : levelCount;
  const generator = LevelGenerator(maxAttempts: 200000);
  final levels = <Map<String, Object>>[];
  final watch = Stopwatch()..start();

  for (var n = 1; n <= count; n++) {
    final params = LevelCurve.paramsFor(n);
    final level = generator.generate(params, n);
    levels.add({
      'n': n,
      'par': level.solutionLength,
      'bottles': [for (final b in level.state.bottles) b.layers],
    });
    if (n % 10 == 0) {
      stdout.writeln(
        'level $n ($params) par ${level.solutionLength} '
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
