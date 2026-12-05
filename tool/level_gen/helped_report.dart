// Reports how much the extra bottle eases each bundled level
// (LEVEL_PLAN 5.0.2: helped score should be 0.3-0.6x the free score).
//
//   bash scripts/dart.sh run tool/level_gen/helped_report.dart
//
// Two ratios per level, helped / free:
// - total: the analyzer score (par + traps + dead ends - branching);
// - risk: the same score without par, since an extra bottle hardly
//   shortens a solution.
// Prints the share of levels below, inside and above the band for each,
// and averages per slot. Read-only: the pack is not changed. ~11 min.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:tint_engine/tint_engine.dart';

const low = 0.3;
const high = 0.6;

typedef Row = ({int n, LevelSlot slot, double total, double risk});

Future<void> main() async {
  final watch = Stopwatch()..start();
  final json = jsonDecode(
    File('assets/levels/levels.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final entries = [
    for (final e in json['levels'] as List<dynamic>) e as Map<String, dynamic>,
  ];
  final workers = Platform.numberOfProcessors.clamp(1, 8);
  final parts = await Future.wait([
    for (var w = 0; w < workers; w++)
      Isolate.run(() {
        final rows = <Row>[];
        for (var i = w; i < entries.length; i += workers) {
          final n = entries[i]['n'] as int;
          if (TutorialLevels.board(n) != null) continue;
          rows.add(_measure(n, _parse(entries[i])));
        }
        return rows;
      }),
  ]);
  final rows = [for (final p in parts) ...p]..sort((a, b) => a.n - b.n);

  for (final (name, pick) in [
    ('total', (Row r) => r.total),
    ('risk', (Row r) => r.risk),
  ]) {
    final values = rows.map(pick).toList();
    stdout.writeln(
      '$name ratio: below $low ${values.where((v) => v < low).length}, '
      'in band ${values.where((v) => v >= low && v <= high).length}, '
      'above $high ${values.where((v) => v > high).length}',
    );
    for (final slot in LevelSlot.values) {
      final s = [
        for (final r in rows)
          if (r.slot == slot) pick(r),
      ];
      if (s.isEmpty) continue;
      final mean = s.reduce((a, b) => a + b) / s.length;
      stdout.writeln('  ${slot.name}: mean ${mean.toStringAsFixed(2)}');
    }
  }
  stdout.writeln('${rows.length} levels, ${watch.elapsed.inSeconds}s');
}

Row _measure(int n, LevelState state) {
  const analyzer = LevelAnalyzer();
  final free = analyzer.analyze(state, seed: n);
  final helped = analyzer.analyze(state.withExtraBottle(), seed: n);
  double risk(LevelAnalysis a) => a.score - a.par * LevelAnalyzer.lengthWeight;
  double ratio(double h, double f) => f <= 0 ? 0 : (h < 0 ? 0 : h) / f;
  return (
    n: n,
    slot: LevelCurve.slotFor(n),
    total: ratio(helped.score, free.score),
    risk: ratio(risk(helped), risk(free)),
  );
}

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
