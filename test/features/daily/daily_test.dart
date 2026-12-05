import 'package:flutter_test/flutter_test.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/repositories/daily_repository.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/features/economy/ledger.dart';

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

    group('calendarWeek', () {
      const c = CalendarStamp.claimed;
      const t = CalendarStamp.today;
      const u = CalendarStamp.upcoming;

      test('a new player starts on day 1', () {
        expect(DailyRules.calendarWeek(0, ready: true), [t, u, u, u, u, u, u]);
        expect(DailyRules.calendarWeek(0, ready: false), [u, u, u, u, u, u, u]);
      });

      test('mid-week: past days filled, today next', () {
        expect(DailyRules.calendarWeek(3, ready: true), [c, c, c, t, u, u, u]);
        // Collected today: the last stamp stays in view.
        expect(DailyRules.calendarWeek(4, ready: false), [c, c, c, c, u, u, u]);
      });

      test('a finished week stays full until the next stamp', () {
        expect(DailyRules.calendarWeek(7, ready: false), [c, c, c, c, c, c, c]);
        expect(DailyRules.calendarWeek(7, ready: true), [t, u, u, u, u, u, u]);
        expect(DailyRules.calendarWeek(13, ready: true), [c, c, c, c, c, c, t]);
      });

      test('today pays the reward under its bottle', () {
        for (var count = 0; count < 15; count++) {
          final week = DailyRules.calendarWeek(count, ready: true);
          expect(
            DailyRules.calendarRewards[week.indexOf(t)],
            DailyRules.calendarReward(count),
          );
          expect(week.where((s) => s == t), hasLength(1));
        }
      });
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

    test('calendar pops up by itself once a day, only when ready', () async {
      await cubit.load();
      expect(cubit.state.calendarPopupDue, isTrue);
      await cubit.markCalendarShown();
      expect(cubit.state.calendarPopupDue, isFalse);
      expect(repo.saved.lastPopupKey, 20261204);
      // Claiming keeps the mark; nothing is due after the claim anyway.
      await cubit.claimReward();
      expect(repo.saved.lastPopupKey, 20261204);
      now = DateTime(2026, 12, 5);
      await cubit.load();
      expect(cubit.state.calendarPopupDue, isTrue);
      await cubit.claimReward();
      expect(cubit.state.calendarPopupDue, isFalse);
    });

    test('skipping days does not reset the calendar', () async {
      await cubit.claimReward();
      now = DateTime(2026, 12, 20);
      expect(await cubit.claimReward(), 30);
    });

    test('ad bonus is capped at 6 per day and resets next day', () async {
      await cubit.load();
      expect(cubit.state.bonusAdsLeft, 6);
      for (var i = 0; i < 6; i++) {
        expect(await cubit.claimBonusAd(), 60);
      }
      expect(cubit.state.bonusAdsLeft, 0);
      expect(await cubit.claimBonusAd(), 0);
      now = DateTime(2026, 12, 5);
      await cubit.load();
      expect(cubit.state.bonusAdsLeft, 6);
      expect(await cubit.claimBonusAd(), 60);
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
    test('held streak freezes cover missed days, one each', () async {
      final ledger = Ledger(FakeEconomyRepository(0));
      await ledger.load();
      await ledger.grantItem(HelperItem.streakFreeze, 2, LedgerReason.other);
      cubit = DailyCubit(repo, clock: () => now, ledger: ledger);
      await cubit.completeChallenge();
      now = DateTime(2026, 12, 7);
      await cubit.completeChallenge();
      expect(cubit.state.save.challengeStreak, 2, reason: '2 days covered');
      expect(ledger.itemCount(HelperItem.streakFreeze), 0);
      now = DateTime(2026, 12, 9);
      await cubit.completeChallenge();
      expect(cubit.state.save.challengeStreak, 1, reason: 'none left');
    });

    test('a freeze is not used when too few cover the gap', () async {
      final ledger = Ledger(FakeEconomyRepository(0));
      await ledger.load();
      await ledger.grantItem(HelperItem.streakFreeze, 1, LedgerReason.other);
      cubit = DailyCubit(repo, clock: () => now, ledger: ledger);
      await cubit.completeChallenge();
      now = DateTime(2026, 12, 8);
      await cubit.completeChallenge();
      expect(cubit.state.save.challengeStreak, 1);
      expect(ledger.itemCount(HelperItem.streakFreeze), 1);
    });

    test('days between keys ignores daylight saving', () {
      expect(DailyRules.daysBetween(20260328, 20260330), 2);
      expect(DailyRules.daysBetween(20261231, 20270101), 1);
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
