import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/data/repositories/daily_repository.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/features/reminders/reminder_planner.dart';
import 'package:tint_tangle/services/notifications/reminder_service.dart';

final _now = DateTime(2026, 12, 4, 15, 20);
final int _today = DailyRules.dateKey(_now);
final int _yesterday = DailyRules.yesterdayKey(_now);

List<Reminder> _plan({
  DailySave save = const DailySave(),
  int cleared = 30,
  DateTime? now,
}) {
  final at = now ?? _now;
  return ReminderPlanner.plan(
    now: at,
    daily: DailyState(save: save, todayKey: DailyRules.dateKey(at)),
    clearedLevels: cleared,
  );
}

void main() {
  test('one a day: days 1-3, then every 3 days, a last one on day 14', () {
    final plan = _plan();
    expect(plan.map((r) => r.at.day), [5, 6, 7, 10, 13, 16, 18]);
    expect(plan.map((r) => r.at).toSet(), hasLength(plan.length));
    expect(plan.map((r) => r.id).toSet(), hasLength(plan.length));
    expect(plan.last.title, 'The lab misses you');
  });

  test('at the hour of the last visit, kept between 9:00 and 21:00', () {
    expect(_plan().first.at, DateTime(2026, 12, 5, 15));
    expect(_plan(now: DateTime(2026, 12, 4, 2)).first.at.hour, 9);
    expect(_plan(now: DateTime(2026, 12, 4, 23, 50)).first.at.hour, 21);
  });

  test('crosses month ends', () {
    final plan = _plan(now: DateTime(2026, 12, 30, 12));
    expect(plan.first.at, DateTime(2026, 12, 31, 12));
    expect(plan[1].at, DateTime(2027, 1, 1, 12));
  });

  test('before the gift unlocks: a plain nudge', () {
    final plan = _plan(cleared: 2);
    expect(plan.first.title, 'Your potions are waiting');
  });

  test('gift only (levels 5-14) names the next stamp', () {
    final plan = _plan(cleared: 8, save: const DailySave(claimCount: 3));
    expect(plan.first.title, 'Your daily gift is waiting');
    expect(plan.first.body, contains('+${DailyRules.calendarReward(3)}'));
  });

  test('gift and challenge alternate', () {
    final titles = _plan().take(3).map((r) => r.title).toList();
    expect(titles, [
      'Your daily gift is waiting',
      "Today's Grand Brew is ready",
      'Your daily gift is waiting',
    ]);
  });

  test('a streak done today: tomorrow reminds to keep it', () {
    final plan = _plan(
      save: DailySave(lastChallengeKey: _today, challengeStreak: 4),
    );
    expect(plan.first.at.day, 5);
    expect(plan.first.title, 'Keep your 4-day streak');
    expect(plan[1].title, isNot(contains('streak')));
  });

  test('a streak that ends tonight: one reminder today, once', () {
    final plan = _plan(
      save: DailySave(lastChallengeKey: _yesterday, challengeStreak: 3),
    );
    expect(plan.first.at, DateTime(2026, 12, 4, 20));
    expect(plan.first.title, 'Your 3-day streak ends tonight');
    expect(plan.where((r) => r.title.contains('streak')), hasLength(1));
  });

  test('no streak reminder when the hour has passed or is too close', () {
    final late = _plan(
      now: DateTime(2026, 12, 4, 21, 45),
      save: DailySave(lastChallengeKey: _yesterday, challengeStreak: 3),
    );
    expect(late.first.at.day, 5);
  });

  test('a broken or 1-day streak is not mentioned', () {
    final broken = _plan(
      save: const DailySave(lastChallengeKey: 20261201, challengeStreak: 9),
    );
    final single = _plan(
      save: DailySave(lastChallengeKey: _today, challengeStreak: 1),
    );
    for (final plan in [broken, single]) {
      expect(plan.where((r) => r.title.contains('streak')), isEmpty);
    }
  });

  test('the streak reminder needs the challenge unlocked', () {
    final plan = _plan(
      cleared: 10,
      save: DailySave(lastChallengeKey: _yesterday, challengeStreak: 3),
    );
    expect(plan.where((r) => r.title.contains('streak')), isEmpty);
  });
}
