import 'package:equatable/equatable.dart';

/// Numbers achievements are measured against, gathered from the cubits
/// that own them (progress, potion shop, daily, engagement).
class AchievementStats extends Equatable {
  const AchievementStats({
    this.cleared = 0,
    this.stars = 0,
    this.ordersServed = 0,
    this.bestStreak = 0,
    this.challengeStreak = 0,
    this.missionsDone = 0,
    this.zenSolved = 0,
  });

  final int cleared;
  final int stars;
  final int ordersServed;
  final int bestStreak;
  final int challengeStreak;
  final int missionsDone;
  final int zenSolved;

  @override
  List<Object?> get props => [
    cleared,
    stars,
    ordersServed,
    bestStreak,
    challengeStreak,
    missionsDone,
    zenSolved,
  ];
}

/// One-time goals with a fixed coin reward. [id] is stored in saves:
/// never rename one.
enum Achievement {
  levels50('levels_50', 'Clear 50 levels', 50, 80),
  levels150('levels_150', 'Clear 150 levels', 150, 120),
  levels300('levels_300', 'Clear all 300 levels', 300, 200),
  stars300('stars_300', 'Collect 300 stars', 300, 120),
  orders25('orders_25', 'Serve 25 potion orders', 25, 80),
  streak10('streak_10', 'Win 10 levels in a row', 10, 80),
  daily7('daily_7', 'Solve the Daily 7 days in a row', 7, 100),
  missions30('missions_30', 'Complete 30 daily missions', 30, 80),
  zen25('zen_25', 'Solve 25 Zen levels', 25, 60);

  Achievement(this.id, this.title, this.target, this.coins);

  final String id;
  final String title;
  final int target;
  final int coins;

  int progress(AchievementStats s) => switch (this) {
    levels50 || levels150 || levels300 => s.cleared,
    stars300 => s.stars,
    orders25 => s.ordersServed,
    streak10 => s.bestStreak,
    daily7 => s.challengeStreak,
    missions30 => s.missionsDone,
    zen25 => s.zenSolved,
  }.clamp(0, target);

  bool done(AchievementStats s) => progress(s) >= target;
}
