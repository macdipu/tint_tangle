import 'package:test/test.dart';
import 'package:tint_engine/tint_engine.dart';

void main() {
  const check = OpeningCheck();
  const generator = LevelGenerator();
  const repair = OpeningRepair();

  /// First generated 8-colour layout that can be lost within 3 moves.
  LevelState trappedLayout() {
    for (var seed = 1; ; seed++) {
      final state = generator
          .generate(const LevelParams(colors: 8), seed)
          .state;
      if (!check.isSafe(state)) return state;
    }
  }

  List<int> colourCounts(LevelState s) {
    final counts = List.filled(16, 0);
    for (final b in s.bottles) {
      for (final c in b.layers) {
        counts[c]++;
      }
    }
    return counts;
  }

  group('OpeningRepair', () {
    test('removes every trap within 3 moves', () {
      final start = trappedLayout();
      final fixed = repair.repair(start, seed: 7);
      expect(fixed, isNotNull);
      expect(check.isSafe(fixed!), isTrue);
      expect(const Solver().solve(fixed).isSolved, isTrue);
    }, timeout: const Timeout(Duration(minutes: 3)));

    test('keeps size, colours and empty bottles; no solved bottle', () {
      final start = trappedLayout();
      final fixed = repair.repair(start, seed: 7)!;
      expect(fixed.bottleCount, start.bottleCount);
      expect(colourCounts(fixed), colourCounts(start));
      for (var i = 0; i < start.bottleCount; i++) {
        expect(fixed.bottles[i].isEmpty, start.bottles[i].isEmpty);
        expect(fixed.bottles[i].capacity, start.bottles[i].capacity);
      }
      expect(fixed.bottles.any((b) => b.isSolved && !b.isEmpty), isFalse);
    }, timeout: const Timeout(Duration(minutes: 3)));

    test('is deterministic', () {
      final start = trappedLayout();
      expect(repair.repair(start, seed: 3), repair.repair(start, seed: 3));
    }, timeout: const Timeout(Duration(minutes: 3)));

    test('returns a safe layout unchanged', () {
      final board = TutorialLevels.board(2)!;
      expect(repair.repair(board, seed: 1), board);
    });

    test('returns null when the step budget runs out', () {
      const none = OpeningRepair(maxSteps: 0);
      expect(none.repair(trappedLayout(), seed: 1), isNull);
    }, timeout: const Timeout(Duration(minutes: 3)));
  });
}
