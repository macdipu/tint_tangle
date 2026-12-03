import 'package:test/test.dart';
import 'package:tint_engine/tint_engine.dart';

void main() {
  group('SeededRng', () {
    test('same seed gives the same sequence', () {
      final a = SeededRng(42);
      final b = SeededRng(42);
      expect(
        List.generate(20, (_) => a.nextUint32()),
        List.generate(20, (_) => b.nextUint32()),
      );
    });

    test('matches the reference mulberry32 (JavaScript) output', () {
      // Reference values computed with the canonical JS implementation using
      // Math.imul. Also guards against changes that would alter every level.
      final r1 = SeededRng(1);
      expect(
        [r1.nextUint32(), r1.nextUint32(), r1.nextUint32()],
        [2693262067, 11749833, 2265367787],
      );
      final r42 = SeededRng(42);
      expect([r42.nextUint32(), r42.nextUint32()], [2581720956, 1925393290]);
    });

    test('different seeds differ', () {
      expect(SeededRng(1).nextUint32(), isNot(SeededRng(2).nextUint32()));
    });

    test('nextInt stays in range and covers it', () {
      final r = SeededRng(7);
      final seen = <int>{};
      for (var i = 0; i < 500; i++) {
        final v = r.nextInt(5);
        expect(v, inInclusiveRange(0, 4));
        seen.add(v);
      }
      expect(seen, {0, 1, 2, 3, 4});
    });

    test('nextDouble is in [0, 1)', () {
      final r = SeededRng(9);
      for (var i = 0; i < 200; i++) {
        expect(r.nextDouble(), inInclusiveRange(0, 0.9999999999));
      }
    });

    test('shuffle keeps all items and is deterministic', () {
      final a = List.generate(20, (i) => i);
      final b = List.generate(20, (i) => i);
      SeededRng(5).shuffle(a);
      SeededRng(5).shuffle(b);
      expect(a, b);
      expect([...a]..sort(), List.generate(20, (i) => i));
      expect(a, isNot(List.generate(20, (i) => i)));
    });
  });
}
