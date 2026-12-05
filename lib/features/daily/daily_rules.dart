import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/features/economy/economy_config.dart';

/// Daily Challenge and reward calendar rules (RETENTION_HABIT_REVENUE 3,
/// PLAY_POLICY_HOOKS_COIN_ECONOMY D.1). Pure so tests and tuning are easy.
abstract final class DailyRules {
  /// Levels cleared before each feature appears (retention doc).
  static const calendarUnlockLevel = 5;
  static const challengeUnlockLevel = 15;

  static int get challengeReward => EconomyConfig.current.dailyChallengeReward;

  /// Rewarded-ad coin bonus in the shop, per day (coin economy doc D.1).
  static int get bonusAdCoins => EconomyConfig.current.bonusAdCoins;
  static int get bonusAdsPerDay => EconomyConfig.current.bonusAdsPerDay;

  /// Coins for each calendar stamp; the 7th also gives a hint and bottle
  /// once those exist as inventory items.
  static List<int> get calendarRewards => EconomyConfig.current.calendarRewards;

  static int calendarReward(int claimCount) =>
      calendarRewards[claimCount % calendarRewards.length];

  /// The 7 stamps of the calendar week to show after [claimCount] claims.
  ///
  /// When [ready] today is the next stamp. Otherwise the last stamp taken
  /// stays in view, so a just-finished week still shows all 7 filled until
  /// tomorrow. Missing days never empty a stamp (nothing is taken away).
  static List<CalendarStamp> calendarWeek(
    int claimCount, {
    required bool ready,
  }) {
    final n = calendarRewards.length;
    final today = ready ? claimCount % n : -1;
    final lastClaimed = ready
        ? today - 1
        : (claimCount == 0 ? -1 : (claimCount - 1) % n);
    return List.generate(
      n,
      (i) => i <= lastClaimed
          ? CalendarStamp.claimed
          : i == today
          ? CalendarStamp.today
          : CalendarStamp.upcoming,
    );
  }

  /// Local calendar day as yyyymmdd.
  static int dateKey(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

  /// Inverse of [dateKey].
  static DateTime dateOf(int key) =>
      DateTime(key ~/ 10000, key ~/ 100 % 100, key % 100);

  /// Whole days from [fromKey] to [toKey] (both yyyymmdd); daylight saving
  /// cannot shift it.
  static int daysBetween(int fromKey, int toKey) {
    DateTime utc(int k) => DateTime.utc(k ~/ 10000, k ~/ 100 % 100, k % 100);
    return utc(toKey).difference(utc(fromKey)).inDays;
  }

  static int yesterdayKey(DateTime d) =>
      dateKey(DateTime(d.year, d.month, d.day - 1));

  /// Mon-Wed easier, Thu-Sat medium, Sun the hardest. Capped at 7 colours:
  /// the challenge unlocks at level 15, when players have seen about 5.
  static LevelParams challengeParams(DateTime d) {
    final colors = switch (d.weekday) {
      DateTime.monday || DateTime.tuesday || DateTime.wednesday => 5,
      DateTime.sunday => 7,
      _ => 6,
    };
    return LevelParams(colors: colors);
  }

  /// Seeds tried for a layout without opening traps.
  static const challengeSeeds = 12;

  /// Same puzzle for everyone on a given day: the first layout whose first
  /// 3 moves cannot lose, with the exact minimum as par. Takes up to a few
  /// hundred milliseconds; call it off the UI thread.
  static LevelData challengeLevel(DateTime d) {
    const generator = LevelGenerator();
    const opening = OpeningCheck();
    final params = challengeParams(d);
    final base = dateKey(d) * 100;
    var state = generator.generate(params, base).state;
    for (var k = 0; k < challengeSeeds; k++) {
      final candidate = k == 0
          ? state
          : generator.generate(params, base + k).state;
      if (opening.isSafe(candidate)) {
        state = candidate;
        break;
      }
    }
    final found = const Solver(maxNodes: 60000).solve(state).solutionLength;
    final exact = const Solver(weight: 1, maxNodes: 150000).solve(state);
    final par = exact.isSolved && exact.solutionLength < found
        ? exact.solutionLength
        : found;
    return LevelData(number: 0, board: state, par: par);
  }
}

/// One day on the 7-day reward calendar.
enum CalendarStamp {
  /// Already collected.
  claimed,

  /// Ready to collect now.
  today,

  /// A later day of the week.
  upcoming,
}
