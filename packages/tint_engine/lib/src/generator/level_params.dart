import 'package:equatable/equatable.dart';
import 'package:tint_engine/src/model/bottle.dart';

/// Inputs that shape one level.
class LevelParams extends Equatable {
  const LevelParams({
    required this.colors,
    this.emptyBottles = 2,
    this.capacity = defaultBottleCapacity,
  }) : assert(colors >= 2, 'Need at least 2 colors'),
       assert(emptyBottles >= 1, 'Need at least 1 empty bottle');

  final int colors;
  final int emptyBottles;
  final int capacity;

  int get bottleCount => colors + emptyBottles;

  @override
  List<Object?> get props => [colors, emptyBottles, capacity];

  @override
  String toString() => 'LevelParams($colors colors, $emptyBottles empty)';
}

/// Kind of level inside each block of 10 (LEVEL_PLAN section 3.2).
enum LevelSlot { breather, normal, medium, hard, mediumHard, boss }

/// Maps a level number to [LevelParams] following LEVEL_PLAN sections 3 and 4.
abstract final class LevelCurve {
  static const maxColors = 12;

  /// Block slot 1..10 for [level].
  static int slotIndex(int level) => (level - 1) % 10 + 1;

  static LevelSlot slotFor(int level) {
    return switch (slotIndex(level)) {
      1 || 6 => LevelSlot.breather,
      4 || 8 => LevelSlot.medium,
      5 => LevelSlot.hard,
      9 => LevelSlot.mediumHard,
      10 => LevelSlot.boss,
      _ => LevelSlot.normal,
    };
  }

  static LevelParams paramsFor(int level) {
    assert(level >= 1, 'Levels start at 1');
    // Levels 1 and 2 are hand-made (TutorialLevels); level 3 introduces
    // the empty bottle with two colours.
    if (level <= 3) return const LevelParams(colors: 2, emptyBottles: 1);

    // Always two empty bottles: with one, nearly every layout has a fatal
    // first move (measured: 0 of 24 candidates safe), which LEVEL_PLAN 5.1
    // forbids. Hard levels get more colours and more opening traps instead.
    var colors = _baseColors(level);

    // Levels 1-20 stay smooth: no spikes, per the onboarding rule.
    if (level > 20) {
      switch (slotFor(level)) {
        case LevelSlot.breather:
          colors -= 1;
        case LevelSlot.hard || LevelSlot.mediumHard:
          colors += 1;
        case LevelSlot.boss:
          colors += level > 40 ? 2 : 1;
        case LevelSlot.normal || LevelSlot.medium:
          break;
      }
    } else if (level == 10) {
      colors = 5;
    } else if (level == 20) {
      colors = 6;
    }

    return LevelParams(colors: colors.clamp(2, maxColors));
  }

  /// Base color count by tier, interpolated across each range.
  static int _baseColors(int level) {
    const tiers = <(int start, int end, int lo, int hi)>[
      (4, 10, 3, 4),
      (11, 20, 4, 6),
      (21, 40, 6, 7),
      (41, 60, 7, 8),
      (61, 100, 8, 9),
      (101, 150, 9, 10),
      (151, 300, 10, 12),
    ];
    for (final (start, end, lo, hi) in tiers) {
      if (level <= end) {
        final span = end - start + 1;
        return lo + ((level - start) * (hi - lo + 1)) ~/ span;
      }
    }
    return maxColors;
  }
}
