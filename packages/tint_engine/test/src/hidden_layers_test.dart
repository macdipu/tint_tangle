import 'package:test/test.dart';
import 'package:tint_engine/tint_engine.dart';

void main() {
  group('Bottle hidden layers', () {
    test('the top layer is never covered', () {
      expect(Bottle(const [0, 1], hidden: 5).hidden, 1);
      expect(Bottle(const [], hidden: 2).hidden, 0);
    });

    test('a covered layer shows once it reaches the top', () {
      final b = Bottle(const [0, 1, 2, 3], hidden: 2);
      expect(b.isHidden(1), isTrue);
      final after = b.removeTop(2);
      expect(after.hidden, 1);
      expect(after.isHidden(1), isFalse);
      expect(after.isHidden(0), isTrue);
    });

    test('a revealed layer stays revealed after an undo', () {
      final b = Bottle(const [0, 1, 2], hidden: 2).removeTop(1).addTop(2, 1);
      expect(b.hidden, 1);
    });

    test('a finished bottle shows everything', () {
      final b = Bottle(const [3, 3], hidden: 1).addTop(3, 2);
      expect(b.isSolved, isTrue);
      expect(b.hidden, 0);
    });

    test('covering does not change pours or the solver key', () {
      final plain = LevelState.fromLayers(const [
        [0, 1, 0, 1],
        [1, 0, 1, 0],
        [],
        [],
      ]);
      final covered = LevelState([
        for (final b in plain.bottles) b.withHidden(2),
      ]);
      expect(covered.canonicalKey, plain.canonicalKey);
      expect(
        PourRules.legalMoves(covered).length,
        PourRules.legalMoves(plain).length,
      );
    });
  });

  group('HiddenLayers', () {
    LevelState board(int level) => const LevelGenerator()
        .generate(LevelCurve.paramsFor(level), level)
        .state;

    int covered(LevelState s) => s.bottles.fold(0, (n, b) => n + b.hidden);

    test('nothing is covered before level 41', () {
      for (final level in [1, 25, 40]) {
        final s = board(level);
        expect(HiddenLayers.apply(s, level), s);
      }
    });

    test('level 41 covers only a couple of layers', () {
      expect(
        covered(HiddenLayers.apply(board(41), 41)),
        HiddenLayers.introCount,
      );
    });

    test('later levels cover more, within the per-bottle cap', () {
      final mid = HiddenLayers.apply(board(62), 62);
      final late = HiddenLayers.apply(board(162), 162);
      expect(covered(late), greaterThan(covered(mid)));
      for (final b in [...mid.bottles, ...late.bottles]) {
        expect(b.hidden, lessThanOrEqualTo(HiddenLayers.maxPerBottle));
        if (b.isEmpty) expect(b.hidden, 0);
      }
    });

    test('is the same every time', () {
      final s = board(77);
      expect(HiddenLayers.apply(s, 77), HiddenLayers.apply(s, 77));
    });

    test('attempt 0 is the default spread, others move layers', () {
      final s = board(77);
      final first = HiddenLayers.apply(s, 77);
      // Spelled out on purpose: attempt 0 must be the default spread.
      // ignore: avoid_redundant_argument_values
      expect(HiddenLayers.apply(s, 77, attempt: 0), first);
      final other = HiddenLayers.apply(s, 77, attempt: 3);
      expect(covered(other), covered(first));
      expect(other, isNot(first));
    });

    test('count replaces the level share', () {
      final s = board(162);
      expect(covered(HiddenLayers.apply(s, 162, count: 3)), 3);
      expect(HiddenLayers.apply(s, 162, count: 0), s);
    });

    test('breathers cover less than their neighbours', () {
      expect(HiddenLayers.shareFor(51), lessThan(HiddenLayers.shareFor(52)));
    });
  });
}
