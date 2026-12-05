import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/data/repositories/daily_repository.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/menu/widgets/daily_countdown.dart';
import 'package:tint_tangle/features/menu/widgets/menu_streak.dart';

DailyState _state(int today, {int last = 0, int streak = 3}) => DailyState(
  todayKey: today,
  save: DailySave(lastChallengeKey: last, challengeStreak: streak),
);

void main() {
  group('MenuStreak', () {
    test('alive when solved today or yesterday', () {
      expect(MenuStreak.days(_state(20261204, last: 20261204)), 3);
      expect(MenuStreak.days(_state(20261204, last: 20261203)), 3);
      // Across a month end.
      expect(MenuStreak.days(_state(20261201, last: 20261130)), 3);
    });

    test('broken after a missed day, and 0 before loading', () {
      expect(MenuStreak.days(_state(20261204, last: 20261202)), 0);
      expect(
        MenuStreak.days(_state(20261204, last: 20261202), freezes: 1),
        3,
        reason: 'a held freeze keeps it lit',
      );
      expect(MenuStreak.days(_state(0, last: 20261204)), 0);
      expect(MenuStreak.days(_state(20261204)), 0);
    });
  });

  group('DailyCountdown', () {
    test('counts to local midnight', () {
      expect(
        DailyCountdown.untilTomorrow(DateTime(2026, 12, 4, 18, 30)),
        const Duration(hours: 5, minutes: 30),
      );
    });

    test('labels hours and minutes, never 0m', () {
      expect(
        DailyCountdown.label(const Duration(hours: 5, minutes: 30)),
        '5h 30m',
      );
      expect(DailyCountdown.label(const Duration(minutes: 12)), '12m');
      expect(DailyCountdown.label(const Duration(seconds: 10)), '1m');
      expect(
        DailyCountdown.label(const Duration(hours: 2, seconds: 1)),
        '2h 1m',
      );
    });
  });
}
