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
