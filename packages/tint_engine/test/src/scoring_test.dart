import 'package:test/test.dart';
import 'package:tint_engine/tint_engine.dart';

void main() {
  group('Stars', () {
    test('3 stars within par plus margin', () {
      expect(Stars.rate(moves: 20, par: 20), 3);
      expect(Stars.rate(moves: 22, par: 20), 3, reason: '10% margin');
      expect(Stars.rate(moves: 5, par: 3), 3, reason: 'minimum margin of 2');
    });

    test('2 stars up to 40 percent over par', () {
      expect(Stars.rate(moves: 23, par: 20), 2);
      expect(Stars.rate(moves: 28, par: 20), 2);
    });

    test('1 star beyond that', () {
      expect(Stars.rate(moves: 29, par: 20), 1);
    });

    test('any helper caps at 1 star', () {
      expect(Stars.rate(moves: 20, par: 20, helpersUsed: 1), 1);
    });
  });

  group('LevelAnalyzer', () {
    const generator = LevelGenerator();
    const analyzer = LevelAnalyzer();

    test('unsolvable level scores as not solvable', () {
      final s = LevelState.fromLayers(const [
        [1, 2, 1, 2],
        [2, 1, 2, 1],
      ]);
      final a = analyzer.analyze(s);
      expect(a.solvable, isFalse);
      expect(a.score, 0);
    });

    test('analysis is deterministic for the same seed', () {
      final g = generator.generate(const LevelParams(colors: 5), 11);
      expect(
        analyzer.analyze(g.state, seed: 3),
        analyzer.analyze(g.state, seed: 3),
      );
    });

    test('metrics are sane', () {
      final g = generator.generate(const LevelParams(colors: 6), 21);
      final a = analyzer.analyze(g.state);
      expect(a.solvable, isTrue);
      expect(a.solutionLength, g.solutionLength);
      expect(a.deadEndRate, inInclusiveRange(0, 1));
      expect(a.avgBranching, greaterThan(0));
      expect(a.score, greaterThan(0));
    });

    test('more colors score higher on average', () {
      double avgScore(int colors) {
        var total = 0.0;
        const n = 12;
        for (var seed = 1; seed <= n; seed++) {
          final g = generator.generate(LevelParams(colors: colors), seed);
          total += analyzer.analyze(g.state, seed: seed).score;
        }
        return total / n;
      }

      expect(avgScore(8), greaterThan(avgScore(4)));
    });

    test('two-path rule: extra bottle keeps it solvable and eases it', () {
      // Hard-style levels: 1 empty bottle.
      var freeTotal = 0.0;
      var helpedTotal = 0.0;
      const n = 15;
      for (var seed = 1; seed <= n; seed++) {
        final g = generator.generate(
          const LevelParams(colors: 7, emptyBottles: 1),
          seed,
        );
        final free = analyzer.analyze(g.state, seed: seed);
        final helped = analyzer.analyze(g.state.withExtraBottle(), seed: seed);
        expect(free.solvable, isTrue, reason: 'free path, seed $seed');
        expect(helped.solvable, isTrue, reason: 'helped path, seed $seed');
        freeTotal += free.score;
        helpedTotal += helped.score;
      }
      expect(
        helpedTotal,
        lessThan(freeTotal),
        reason: 'an extra bottle must lower difficulty on average',
      );
    }, timeout: const Timeout(Duration(minutes: 5)));
  });
}
