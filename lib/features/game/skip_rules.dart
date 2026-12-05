import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/features/economy/economy_config.dart';

/// Skipping a level for coins (design R4): the level counts as cleared
/// with no stars, a few times a day at most, never on boss levels, the
/// Daily, Zen or a level already cleared, and never in the tutorial.
abstract final class SkipRules {
  /// Levels up to here teach the game: no skipping.
  static const tutorialLevels = 5;

  static int get price => EconomyConfig.current.skipLevelPrice;
  static int get perDay => EconomyConfig.current.skipsPerDay;

  /// May [level] be skipped at all? [firstClear] is false for a level
  /// already cleared (replaying for stars).
  static bool allowed(int level, {required bool firstClear}) =>
      firstClear &&
      level > tutorialLevels &&
      LevelCurve.slotFor(level) != LevelSlot.boss;

  /// Skips left today, given the last skip day and count.
  static int left({
    required int todayKey,
    required int skipDay,
    required int skipsThatDay,
  }) {
    // A clock moved back before the last skip day allows nothing.
    if (todayKey < skipDay) return 0;
    if (todayKey > skipDay) return perDay;
    return (perDay - skipsThatDay).clamp(0, perDay);
  }
}
