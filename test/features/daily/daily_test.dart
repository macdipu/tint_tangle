import 'package:flutter_test/flutter_test.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/repositories/daily_repository.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';

void main() {
  group('DailyRules', () {
    test('date keys, including month boundaries', () {
      expect(DailyRules.dateKey(DateTime(2026, 12, 4)), 20261204);
      expect(DailyRules.yesterdayKey(DateTime(2026, 3)), 20260228);
      expect(DailyRules.yesterdayKey(DateTime(2027)), 20261231);
    });

    test('calendar rewards cycle every 7 stamps', () {
      expect(DailyRules.calendarReward(0), 20);
      expect(DailyRules.calendarReward(6), 150);
      expect(DailyRules.calendarReward(7), 20);
    });

    test('challenge is the same on a given day and solvable', () {
      final day = DateTime(2026, 12, 6); // Sunday: biggest puzzle
      final a = DailyRules.challengeLevel(day);
      final b = DailyRules.challengeLevel(day);
      expect(a.board, b.board);
      expect(a.par, greaterThan(0));
      expect(a.board.bottleCount, 7 + 2);
    });

    test('a week of challenges stays small and has a safe opening', () {
      for (var i = 0; i < 7; i++) {
        final day = DateTime(2026, 12, 7 + i);
        final level = DailyRules.challengeLevel(day);
        expect(level.board.bottleCount - 2, lessThanOrEqualTo(7));
        expect(
          const OpeningCheck().isSafe(level.board),
          isTrue,
          reason: '$day',
        );
      }
    });
  });

  group('DailyCubit', () {
    late FakeDailyRepository repo;
    late DateTime now;
    late DailyCubit cubit;

    setUp(() {
      repo = FakeDailyRepository();
      now = DateTime(2026, 12, 4);
      cubit = DailyCubit(repo, clock: () => now);
    });

    test('calendar pays once per day and advances', () async {
      expect(await cubit.claimReward(), 20);
      expect(await cubit.claimReward(), 0);
      now = DateTime(2026, 12, 5);
      expect(await cubit.claimReward(), 30);
    });

    test('skipping days does not reset the calendar', () async {
      await cubit.claimReward();
      now = DateTime(2026, 12, 20);
      expect(await cubit.claimReward(), 30);
    });

    test('ad bonus is capped at 5 per day and resets next day', () async {
      await cubit.load();
      expect(cubit.state.bonusAdsLeft, 5);
      for (var i = 0; i < 5; i++) {
        expect(await cubit.claimBonusAd(), 50);
      }
      expect(cubit.state.bonusAdsLeft, 0);
      expect(await cubit.claimBonusAd(), 0);
      now = DateTime(2026, 12, 5);
      await cubit.load();
      expect(cubit.state.bonusAdsLeft, 5);
      expect(await cubit.claimBonusAd(), 50);
    });

    test('challenge pays once a day and builds a streak', () async {
      expect(await cubit.completeChallenge(), 100);
      expect(await cubit.completeChallenge(), 0);
      expect(cubit.state.save.challengeStreak, 1);
      now = DateTime(2026, 12, 5);
      await cubit.completeChallenge();
      expect(cubit.state.save.challengeStreak, 2);
      now = DateTime(2026, 12, 8);
      await cubit.completeChallenge();
      expect(cubit.state.save.challengeStreak, 1);
    });
    test('moving the clock back unlocks nothing', () async {
      now = DateTime(2026, 12, 5);
      await cubit.claimReward();
      await cubit.completeChallenge();
      await cubit.claimBonusAd();
      now = DateTime(2026, 12, 4);
      expect(await cubit.claimReward(), 0);
      expect(await cubit.completeChallenge(), 0);
      expect(await cubit.claimBonusAd(), 0);
      expect(cubit.state.clockMovedBack, isTrue);
      // Back to the real day: still nothing new today.
      now = DateTime(2026, 12, 5);
      expect(await cubit.claimReward(), 0);
      expect(cubit.state.challengeDone, isTrue);
      // The next real day works again.
      now = DateTime(2026, 12, 6);
      expect(await cubit.claimReward(), 30);
    });

    test('a challenge started before midnight credits its own day', () async {
      now = DateTime(2026, 12, 5);
      expect(await cubit.completeChallenge(dayKey: 20261204), 100);
      expect(cubit.state.save.lastChallengeKey, 20261204);
      // Today's challenge is still open.
      expect(cubit.state.challengeDone, isFalse);
      expect(await cubit.completeChallenge(), 100);
      expect(cubit.state.save.challengeStreak, 2);
    });

    test('a challenge for a future day pays nothing', () async {
      expect(await cubit.completeChallenge(dayKey: 20261205), 0);
    });
  });
}
