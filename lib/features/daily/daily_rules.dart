import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';

/// Daily Challenge and reward calendar rules (RETENTION_HABIT_REVENUE 3,
/// PLAY_POLICY_HOOKS_COIN_ECONOMY D.1). Pure so tests and tuning are easy.
abstract final class DailyRules {
  /// Levels cleared before each feature appears (retention doc).
  static const calendarUnlockLevel = 5;
  static const challengeUnlockLevel = 15;

  static const challengeReward = 100;

  /// Rewarded-ad coin bonus in the shop, per day (coin economy doc D.1).
  static const bonusAdCoins = 50;
  static const bonusAdsPerDay = 5;

  /// Coins for each calendar stamp; the 7th also gives a hint and bottle
  /// once those exist as inventory items.
  static const calendarRewards = [20, 30, 40, 60, 80, 100, 150];

  static int calendarReward(int claimCount) =>
      calendarRewards[claimCount % calendarRewards.length];

  /// Local calendar day as yyyymmdd.
  static int dateKey(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

  /// Inverse of [dateKey].
  static DateTime dateOf(int key) =>
      DateTime(key ~/ 10000, key ~/ 100 % 100, key % 100);

  static int yesterdayKey(DateTime d) =>
      dateKey(DateTime(d.year, d.month, d.day - 1));

  /// Mon-Wed easier, Thu-Sat medium, Sun a boss-sized puzzle.
  static LevelParams challengeParams(DateTime d) {
    final colors = switch (d.weekday) {
      DateTime.monday || DateTime.tuesday || DateTime.wednesday => 6,
      DateTime.sunday => 9,
      _ => 7,
    };
    return LevelParams(colors: colors);
  }

  /// Same puzzle for everyone on a given day.
  static LevelData challengeLevel(DateTime d) {
    final generated = const LevelGenerator().generate(
      challengeParams(d),
      dateKey(d),
    );
    return LevelData(
      number: 0,
      board: generated.state,
      par: generated.solutionLength,
    );
  }
}
