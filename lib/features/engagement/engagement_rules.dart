import 'dart:math';

import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/features/engagement/engagement_save.dart';

/// Daily missions, win streak and chest rules (RETENTION_HABIT_REVENUE,
/// PLAY_POLICY_HOOKS_COIN_ECONOMY D.1). Every reward is fixed and shown
/// before it is taken: no random rewards, nothing gambling-like.
abstract final class EngagementRules {
  static const missionsPerDay = 3;

  /// Target and coins for each mission kind.
  static const Map<MissionKind, int> missionTarget = {
    MissionKind.winLevels: 3,
    MissionKind.threeStars: 2,
    MissionKind.noHelpers: 2,
    MissionKind.serveOrders: 1,
  };
  static const Map<MissionKind, int> missionCoins = {
    MissionKind.winLevels: 20,
    MissionKind.threeStars: 25,
    MissionKind.noHelpers: 25,
    MissionKind.serveOrders: 20,
  };

  /// Free chest: fixed coins, once every [chestEvery].
  static const chestEvery = Duration(hours: 4);
  static const chestCoins = 15;

  /// Milestone chest: one per [milestoneLevels] levels cleared, fixed
  /// coins plus one hint.
  static const milestoneLevels = 10;
  static const milestoneCoins = 60;

  /// Days away that earn a welcome-back gift, and the gift: fixed coins
  /// plus one hint. Nothing is ever taken for being away.
  static const returnAfterDays = 7;
  static const returnCoins = 80;

  /// [save] after an app open on [todayKey]: remembers the day and sets the
  /// welcome-back gift when the player was away long enough.
  static EngagementSave seen(EngagementSave save, int todayKey) {
    if (todayKey <= save.lastSeenDay) return save;
    final away =
        save.lastSeenDay != 0 &&
        DailyRules.daysBetween(save.lastSeenDay, todayKey) >= returnAfterDays;
    return save.copyWith(
      lastSeenDay: todayKey,
      returnGiftPending: save.returnGiftPending || away,
    );
  }

  /// Streak lengths that pay, and what they pay; every 10 after the last
  /// pays the last amount again.
  static const streakBonus = {3: 15, 5: 30, 10: 60};

  static String describe(Mission m) => switch (m.kind) {
    MissionKind.winLevels => 'Win ${m.target} levels',
    MissionKind.threeStars => 'Get 3 stars on ${m.target} levels',
    MissionKind.noHelpers => 'Win ${m.target} levels with no hint or bottle',
    MissionKind.serveOrders =>
      m.target == 1 ? 'Serve a potion order' : 'Serve ${m.target} orders',
  };

  /// Today's missions, the same for the whole day.
  static List<Mission> missionsFor(int dayKey) {
    final kinds = [...MissionKind.values]..shuffle(Random(dayKey));
    return [
      for (final k in kinds.take(missionsPerDay))
        Mission(kind: k, target: missionTarget[k]!),
    ];
  }

  /// [save] with today's missions, rolled when the day has changed. A clock
  /// moved back keeps the newer day's missions.
  static EngagementSave rollDay(EngagementSave save, int todayKey) {
    if (todayKey <= save.missionDay) return save;
    return save.copyWith(missionDay: todayKey, missions: missionsFor(todayKey));
  }

  /// Coins the streak pays on reaching [streak], or 0.
  static int streakBonusFor(int streak) {
    if (streak <= 0) return 0;
    final exact = streakBonus[streak];
    if (exact != null) return exact;
    final last = streakBonus.keys.reduce(max);
    return streak > last && streak % last == 0 ? streakBonus[last]! : 0;
  }

  static bool chestReady(int lastChestMs, int nowMs) =>
      lastChestMs == 0 ||
      (nowMs >= lastChestMs &&
          nowMs - lastChestMs >= chestEvery.inMilliseconds);

  static DateTime nextChest(int lastChestMs) =>
      DateTime.fromMillisecondsSinceEpoch(
        lastChestMs + chestEvery.inMilliseconds,
      );

  /// Milestone chests waiting after [cleared] levels.
  static int milestonesReady(int cleared, int claimed) =>
      max(0, cleared ~/ milestoneLevels - claimed);
}
