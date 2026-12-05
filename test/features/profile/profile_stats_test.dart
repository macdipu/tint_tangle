import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/features/economy/economy_save.dart';
import 'package:tint_tangle/features/economy/ledger_reason.dart';
import 'package:tint_tangle/features/engagement/achievement.dart';
import 'package:tint_tangle/features/engagement/engagement_save.dart';
import 'package:tint_tangle/features/profile/profile_stats.dart';

void main() {
  group('ProfileStats', () {
    test('a fresh player has nothing yet', () {
      final s = ProfileStats.from(
        stars: const {},
        engagement: const EngagementSave(),
        economy: EconomySave.fresh(),
      );
      expect(s.cleared, 0);
      expect(s.chapters, isEmpty);
      expect(s.coinsEarned, 0);
    });

    test('adds up levels, stars and chapters', () {
      final stars = {
        for (var n = 1; n <= 20; n++) n: 3,
        21: 2,
        22: 0, // skipped level: cleared, no stars
      };
      final s = ProfileStats.from(
        stars: stars,
        engagement: const EngagementSave(),
        economy: EconomySave.fresh(),
      );
      expect(s.cleared, 22);
      expect(s.stars, 62);
      expect(s.threeStarClears, 20);
      expect(s.chapters, hasLength(2));
      expect(s.chapters.first.mastered, isTrue);
      expect(s.chapters.last.firstLevel, 21);
      expect(s.chapters.last.lastLevel, 40);
      expect(s.chapters.last.stars, 2);
      expect(s.chapters.last.cleared, 2);
      expect(s.chaptersMastered, 1);
    });

    test('cleared stops at the first gap', () {
      final s = ProfileStats.from(
        stars: const {1: 3, 2: 3, 5: 1},
        engagement: const EngagementSave(),
        economy: EconomySave.fresh(),
      );
      expect(s.cleared, 2);
    });

    test('reads streaks, lab counts and claimed achievements', () {
      final s = ProfileStats.from(
        stars: const {},
        engagement: EngagementSave(
          winStreak: 4,
          bestStreak: 9,
          ordersServed: 12,
          missionsDone: 7,
          zenSolved: 3,
          achievements: {Achievement.orders25.id, 'retired_id'},
        ),
        economy: EconomySave.fresh(),
        dailyStreak: 5,
        giftsCollected: 11,
        daysPlayed: 6,
      );
      expect(s.winStreak, 4);
      expect(s.bestStreak, 9);
      expect(s.ordersServed, 12);
      expect(s.missionsDone, 7);
      expect(s.zenSolved, 3);
      expect(s.achievements, 1, reason: 'unknown ids are not counted');
      expect(s.dailyStreak, 5);
      expect(s.giftsCollected, 11);
      expect(s.daysPlayed, 6);
    });

    test('coins earned counts only earning reasons', () {
      final earned = ProfileStats.coinsEarnedFrom(const {
        LedgerReason.levelWin: LedgerStat(count: 3, total: 90),
        LedgerReason.mission: LedgerStat(count: 1, total: 25),
        LedgerReason.buyItem: LedgerStat(count: 1, total: 500),
        LedgerReason.hint: LedgerStat(count: 2, total: 120),
        LedgerReason.other: LedgerStat(count: 1, total: 900),
      });
      expect(earned, 115);
    });
  });
}
