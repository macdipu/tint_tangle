import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/features/game/attempt/level_attempt.dart';
import 'package:tint_tangle/features/zen/zen_rules.dart';

void main() {
  test('opens at level 30', () {
    expect(ZenRules.unlocked(29), isFalse);
    expect(ZenRules.unlocked(30), isTrue);
  });

  test('calm color count: 4 to 7, one under current levels', () {
    expect(ZenRules.params(30).colors, inInclusiveRange(4, 7));
    expect(ZenRules.params(1000).colors, lessThanOrEqualTo(7));
    expect(ZenRules.params(30).emptyBottles, 2);
  });

  test('the same n gives the same solvable level', () {
    final a = ZenRules.levelFor(3, 40);
    final b = ZenRules.levelFor(3, 40);
    expect(a.board, b.board);
    expect(a.number, ZenRules.level);
    expect(a.par, greaterThan(0));
    expect(ZenRules.levelFor(4, 40).board, isNot(a.board));
  });

  test('one resume slot for Zen', () {
    expect(LevelAttempt.slotFor(level: ZenRules.level), 'zen');
  });
}
