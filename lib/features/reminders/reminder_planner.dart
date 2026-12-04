import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/services/notifications/reminder_service.dart';

/// Which reminders to schedule when the player leaves the app
/// (RETENTION_HABIT_REVENUE 4.4). Pure, so the rules are tested without a
/// device.
///
/// - At most one a day, at the hour the player last played (kept between
///   9:00 and 21:00 so nobody is woken up).
/// - Daily for 3 days, then every 3 days (players who ignore them hear less),
///   one "we miss you" on day 14, then silence until the next visit.
/// - Tonight (at [streakHour]) only when a Daily Challenge streak of 2+
///   ends at midnight.
/// - The plan is rebuilt on every visit, so coming back restarts the cycle.
abstract final class ReminderPlanner {
  /// Days after the last visit that get a reminder.
  static const days = [1, 2, 3, 6, 9, 12, 14];

  static const earliestHour = 9;
  static const latestHour = 21;

  /// Evening hour of the "streak ends tonight" reminder.
  static const streakHour = 20;

  /// Tonight's streak reminder needs at least this much notice.
  static const minNotice = Duration(minutes: 30);

  static List<Reminder> plan({
    required DateTime now,
    required DailyState daily,
    required int clearedLevels,
  }) {
    final hour = now.hour.clamp(earliestHour, latestHour);
    DateTime at(int day) => DateTime(now.year, now.month, now.day + day, hour);

    final save = daily.save;
    final challengeOn = clearedLevels >= DailyRules.challengeUnlockLevel;
    final giftOn = clearedLevels >= DailyRules.calendarUnlockLevel;
    final todayKey = DailyRules.dateKey(now);
    final doneToday = save.lastChallengeKey == todayKey;
    final streakAlive =
        doneToday || save.lastChallengeKey == DailyRules.yesterdayKey(now);
    final streak = streakAlive ? save.challengeStreak : 0;

    final out = <Reminder>[];
    final tonight = DateTime(now.year, now.month, now.day, streakHour);
    if (challengeOn &&
        streak >= 2 &&
        !doneToday &&
        tonight.isAfter(now.add(minNotice))) {
      out.add(
        Reminder(
          id: _id(0),
          at: tonight,
          title: 'Your $streak-day streak ends tonight',
          body: "Brew today's Grand Brew to keep it going.",
        ),
      );
    }
    for (final day in days) {
      out.add(
        _forDay(
          day,
          at(day),
          // A streak can only still be saved the day after the last brew.
          streak: day == 1 && doneToday ? streak : 0,
          challengeOn: challengeOn,
          giftOn: giftOn,
          gift: DailyRules.calendarReward(save.claimCount),
        ),
      );
    }
    return out;
  }

  static int _id(int day) => 100 + day;

  static Reminder _forDay(
    int day,
    DateTime at, {
    required int streak,
    required bool challengeOn,
    required bool giftOn,
    required int gift,
  }) {
    final id = _id(day);
    if (day == days.last) {
      return Reminder(
        id: id,
        at: at,
        title: 'The lab misses you',
        body: 'Your potions are still waiting to be sorted.',
      );
    }
    if (streak >= 2) {
      return Reminder(
        id: id,
        at: at,
        title: 'Keep your $streak-day streak',
        body: "Today's Grand Brew is ready.",
      );
    }
    // Alternate the two daily hooks so the message is not always the same.
    final challengeTurn = challengeOn && (!giftOn || day.isEven);
    if (challengeTurn) {
      return Reminder(
        id: id,
        at: at,
        title: "Today's Grand Brew is ready",
        body: 'One new puzzle, the same for everyone.',
      );
    }
    if (giftOn) {
      return Reminder(
        id: id,
        at: at,
        title: 'Your daily gift is waiting',
        body: "Collect today's stamp: +$gift coins.",
      );
    }
    return Reminder(
      id: id,
      at: at,
      title: 'Your potions are waiting',
      body: 'A fresh puzzle is ready to sort.',
    );
  }
}
