import 'package:equatable/equatable.dart';
import 'package:tint_tangle/features/economy/economy_save.dart';
import 'package:tint_tangle/features/economy/ledger_reason.dart';
import 'package:tint_tangle/features/engagement/achievement.dart';
import 'package:tint_tangle/features/engagement/engagement_save.dart';

/// Stars won in one chapter of the level select.
class ChapterMastery extends Equatable {
  const ChapterMastery({
    required this.index,
    required this.stars,
    required this.cleared,
  });

  /// 0 for levels 1-20.
  final int index;
  final int stars;
  final int cleared;

  int get firstLevel => index * ProfileStats.levelsPerChapter + 1;
  int get lastLevel => firstLevel + ProfileStats.levelsPerChapter - 1;
  int get maxStars => ProfileStats.levelsPerChapter * 3;
  bool get mastered => stars == maxStars;

  @override
  List<Object?> get props => [index, stars, cleared];
}

/// The numbers on the Profile page. Nothing new is counted for it: every
/// number is added up from saves other features already keep (progress,
/// missions and streaks, daily, Potion Shop, ledger).
class ProfileStats extends Equatable {
  const ProfileStats({
    this.cleared = 0,
    this.stars = 0,
    this.threeStarClears = 0,
    this.chapters = const [],
    this.winStreak = 0,
    this.bestStreak = 0,
    this.dailyStreak = 0,
    this.giftsCollected = 0,
    this.ordersServed = 0,
    this.missionsDone = 0,
    this.zenSolved = 0,
    this.achievements = 0,
    this.daysPlayed = 0,
    this.coinsEarned = 0,
  });

  /// [stars] is best stars per level; [dailyStreak] the streak the menu
  /// shows (freezes included); [daysPlayed] the familiar's day count.
  factory ProfileStats.from({
    required Map<int, int> stars,
    required EngagementSave engagement,
    required EconomySave economy,
    int dailyStreak = 0,
    int giftsCollected = 0,
    int daysPlayed = 0,
  }) {
    final byChapter = <int, ({int stars, int cleared})>{};
    for (final MapEntry(key: level, value: s) in stars.entries) {
      if (level < 1) continue;
      final c = (level - 1) ~/ levelsPerChapter;
      final now = byChapter[c] ?? (stars: 0, cleared: 0);
      byChapter[c] = (stars: now.stars + s, cleared: now.cleared + 1);
    }
    final chapters = [
      for (final c in byChapter.keys.toList()..sort())
        ChapterMastery(
          index: c,
          stars: byChapter[c]!.stars,
          cleared: byChapter[c]!.cleared,
        ),
    ];
    var nextLevel = 1;
    while (stars.containsKey(nextLevel)) {
      nextLevel++;
    }
    return ProfileStats(
      cleared: nextLevel - 1,
      stars: stars.values.fold(0, (a, b) => a + b),
      threeStarClears: stars.values.where((s) => s >= 3).length,
      chapters: chapters,
      winStreak: engagement.winStreak,
      bestStreak: engagement.bestStreak,
      dailyStreak: dailyStreak,
      giftsCollected: giftsCollected,
      ordersServed: engagement.ordersServed,
      missionsDone: engagement.missionsDone,
      zenSolved: engagement.zenSolved,
      achievements: Achievement.values
          .where((a) => engagement.achievements.contains(a.id))
          .length,
      daysPlayed: daysPlayed,
      coinsEarned: coinsEarnedFrom(economy.stats),
    );
  }

  /// Same chapter size as the level select shelves.
  static const levelsPerChapter = 20;

  /// Ledger reasons that pay coins in. Listed rather than inferred so a new
  /// spending reason can never inflate the total; `other` (the one-time
  /// import of an old save) is left out because it is not something earned.
  static const Set<String> earnReasons = {
    LedgerReason.levelWin,
    LedgerReason.starBonus,
    LedgerReason.doubleReward,
    LedgerReason.dailyChallenge,
    LedgerReason.dailyCalendar,
    LedgerReason.rewardedAd,
    LedgerReason.refund,
    LedgerReason.potionOrder,
    LedgerReason.doubleOrder,
    LedgerReason.familiarGift,
    LedgerReason.mission,
    LedgerReason.chest,
    LedgerReason.winStreak,
    LedgerReason.zen,
    LedgerReason.achievement,
    LedgerReason.returnGift,
  };

  static int coinsEarnedFrom(Map<String, LedgerStat> stats) => [
    for (final MapEntry(key: reason, value: s) in stats.entries)
      if (earnReasons.contains(reason)) s.total,
  ].fold(0, (a, b) => a + b);

  /// Highest level cleared without a gap (levels are cleared in order).
  final int cleared;
  final int stars;
  final int threeStarClears;

  /// Chapters with at least one level cleared, in order.
  final List<ChapterMastery> chapters;
  final int winStreak;
  final int bestStreak;
  final int dailyStreak;

  /// Daily calendar rewards collected, ever.
  final int giftsCollected;
  final int ordersServed;
  final int missionsDone;
  final int zenSolved;

  /// Achievements claimed, of [Achievement.values].
  final int achievements;

  /// Days with at least one level won.
  final int daysPlayed;
  final int coinsEarned;

  int get chaptersMastered => chapters.where((c) => c.mastered).length;

  @override
  List<Object?> get props => [
    cleared,
    stars,
    threeStarClears,
    chapters,
    winStreak,
    bestStreak,
    dailyStreak,
    giftsCollected,
    ordersServed,
    missionsDone,
    zenSolved,
    achievements,
    daysPlayed,
    coinsEarned,
  ];
}
