import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';

/// The challenge streak as the menu shows it.
abstract final class MenuStreak {
  /// The stored streak while it is still alive (challenge solved today or
  /// yesterday, or the days missed since are covered by [freezes]), else
  /// 0. The save only resets the count on the next solve, so without this
  /// check a long-broken streak would still show lit.
  static int days(DailyState state, {int freezes = 0}) {
    final last = state.save.lastChallengeKey;
    if (last == 0 || state.todayKey == 0) return 0;
    final alive =
        last >= state.todayKey ||
        last == DailyRules.yesterdayKey(DailyRules.dateOf(state.todayKey)) ||
        DailyRules.daysBetween(last, state.todayKey) - 1 <= freezes;
    return alive ? state.save.challengeStreak : 0;
  }
}
