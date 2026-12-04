import 'package:test/test.dart';
import 'package:tint_engine/tint_engine.dart';

void expectWellFormed(LevelState s, LevelParams p) {
  expect(s.bottleCount, p.bottleCount);
  final counts = <int, int>{};
  for (final b in s.bottles) {
    for (final c in b.layers) {
      counts[c] = (counts[c] ?? 0) + 1;
    }
  }
  expect(counts.length, p.colors);
  expect(counts.values.every((n) => n == p.capacity), isTrue);
  expect(s.bottles.where((b) => b.isEmpty).length, p.emptyBottles);
  expect(s.isWon, isFalse, reason: 'level must not start solved');
  expect(
    s.bottles.where((b) => b.isSolved && !b.isEmpty),
    isEmpty,
    reason: 'no bottle may start already solved',
  );
}

void main() {
  const generator = LevelGenerator();
  const solver = Solver(maxNodes: 60000);

  group('LevelGenerator', () {
    test('same params and seed give the identical level', () {
      const p = LevelParams(colors: 5);
      final a = generator.generate(p, 123);
      final b = generator.generate(p, 123);
      expect(a.state, b.state);
      expect(a.solutionLength, b.solutionLength);
    });

    test('different seeds give different levels', () {
      const p = LevelParams(colors: 5);
      expect(
        generator.generate(p, 1).state,
        isNot(generator.generate(p, 2).state),
      );
    });

    test('level 1 shape: 2 colors, 1 empty bottle', () {
      const p = LevelParams(colors: 2, emptyBottles: 1);
      final g = generator.generate(p, 1);
      expectWellFormed(g.state, p);
    });

    test('1000 seeded levels are well formed and solvable', () {
      const params = [
        LevelParams(colors: 3),
        LevelParams(colors: 4),
        LevelParams(colors: 5),
        LevelParams(colors: 6),
        LevelParams(colors: 7),
      ];
      for (var seed = 1; seed <= 1000; seed++) {
        final p = params[seed % params.length];
        final g = generator.generate(p, seed);
        expectWellFormed(g.state, p);
        final r = solver.solve(g.state);
        expect(r.isSolved, isTrue, reason: 'seed $seed $p');
      }
    }, timeout: const Timeout(Duration(minutes: 5)));

    test('every level 1..300 generates and is solvable', () {
      for (var level = 1; level <= 300; level++) {
        final p = LevelCurve.paramsFor(level);
        final g = generator.generate(p, level);
        expectWellFormed(g.state, p);
        expect(
          solver.solve(g.state).isSolved,
          isTrue,
          reason: 'level $level $p',
        );
      }
    }, timeout: const Timeout(Duration(minutes: 10)));
  });

  group('LevelCurve', () {
    test('level 3 introduces the empty bottle with two colours', () {
      expect(
        LevelCurve.paramsFor(3),
        const LevelParams(colors: 2, emptyBottles: 1),
      );
      expect(LevelCurve.paramsFor(4).colors, 3);
    });

    test('every level after the tutorial has 2 empty bottles', () {
      // One empty bottle almost always means a fatal first move.
      for (var l = 4; l <= 2000; l++) {
        expect(LevelCurve.paramsFor(l).emptyBottles, 2, reason: 'level $l');
      }
    });

    test('colors stay within 2..12 up to level 2000', () {
      for (var l = 1; l <= 2000; l++) {
        final c = LevelCurve.paramsFor(l).colors;
        expect(c, inInclusiveRange(2, LevelCurve.maxColors), reason: '$l');
      }
    });

    test('slots follow the 10-level block', () {
      expect(LevelCurve.slotFor(25), LevelSlot.hard);
      expect(LevelCurve.slotFor(26), LevelSlot.breather);
      expect(LevelCurve.slotFor(30), LevelSlot.boss);
      expect(LevelCurve.slotFor(31), LevelSlot.breather);
    });

    test('hard level has more colors than the breather after it', () {
      expect(
        LevelCurve.paramsFor(25).colors,
        greaterThan(LevelCurve.paramsFor(26).colors),
      );
    });

    test('bosses after level 40 get two extra colours', () {
      expect(
        LevelCurve.paramsFor(50).colors,
        LevelCurve.paramsFor(49).colors + 1,
      );
      expect(
        LevelCurve.paramsFor(50).colors,
        greaterThan(LevelCurve.paramsFor(48).colors + 1),
      );
    });

    test('late game is harder than early game on average', () {
      double avg(int from, int to) {
        var total = 0;
        for (var l = from; l <= to; l++) {
          total += LevelCurve.paramsFor(l).colors;
        }
        return total / (to - from + 1);
      }

      expect(avg(151, 200), greaterThan(avg(21, 60)));
      expect(avg(21, 60), greaterThan(avg(4, 20)));
    });
  });
}
