import 'package:test/test.dart';
import 'package:tint_engine/tint_engine.dart';

void main() {
  group('Bottle', () {
    test('empty bottle', () {
      final b = Bottle(const []);
      expect(b.isEmpty, isTrue);
      expect(b.topColor, isNull);
      expect(b.topRunLength, 0);
      expect(b.isUniform, isFalse);
      expect(b.isSolved, isTrue);
      expect(b.freeSpace, 4);
    });

    test('top run counts contiguous top color only', () {
      expect(Bottle(const [1, 2, 2]).topRunLength, 2);
      expect(Bottle(const [2, 1, 2]).topRunLength, 1);
      expect(Bottle(const [3, 3, 3, 3]).topRunLength, 4);
    });

    test('uniform and solved', () {
      expect(Bottle(const [1, 1]).isUniform, isTrue);
      expect(Bottle(const [1, 1]).isSolved, isFalse, reason: 'not full');
      expect(Bottle(const [1, 1, 1, 1]).isSolved, isTrue);
      expect(Bottle(const [1, 1, 1, 2]).isSolved, isFalse);
    });

    test('removeTop and addTop return new bottles', () {
      final b = Bottle(const [1, 2, 2]);
      expect(b.removeTop(2).layers, [1]);
      expect(b.addTop(5, 1).layers, [1, 2, 2, 5]);
      expect(b.layers, [1, 2, 2], reason: 'original untouched');
    });

    test('layers list is unmodifiable', () {
      final b = Bottle(const [1]);
      expect(() => b.layers.add(2), throwsUnsupportedError);
    });

    test('value equality', () {
      expect(Bottle(const [1, 2]), Bottle(const [1, 2]));
      expect(Bottle(const [1, 2]), isNot(Bottle(const [1, 2], capacity: 5)));
    });
  });

  group('LevelState', () {
    test('isWon needs every bottle empty or full uniform', () {
      expect(
        LevelState.fromLayers(const [
          [1, 1, 1, 1],
          [2, 2, 2, 2],
          [],
        ]).isWon,
        isTrue,
      );
      expect(
        LevelState.fromLayers(const [
          [1, 1, 1],
          [1, 2, 2, 2],
          [],
        ]).isWon,
        isFalse,
      );
    });

    test('canonicalKey ignores bottle order', () {
      final a = LevelState.fromLayers(const [
        [1, 2],
        [3],
        [],
      ]);
      final b = LevelState.fromLayers(const [
        [],
        [1, 2],
        [3],
      ]);
      expect(a.canonicalKey, b.canonicalKey);
      expect(a, isNot(b));
    });

    test('withExtraBottle adds one empty bottle', () {
      final s = LevelState.fromLayers(const [
        [1, 2],
      ]);
      final more = s.withExtraBottle();
      expect(more.bottleCount, 2);
      expect(more.bottles.last.isEmpty, isTrue);
      expect(s.bottleCount, 1);
    });
  });
}
