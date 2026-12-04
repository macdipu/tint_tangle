/// Time left until the daily features reset at local midnight.
abstract final class DailyCountdown {
  static Duration untilTomorrow(DateTime now) {
    final midnight = DateTime(now.year, now.month, now.day + 1);
    return midnight.difference(now);
  }

  /// "5h 12m", or "12m" in the last hour. Rounded up so it never shows 0m
  /// while the day has not turned yet.
  static String label(Duration left) {
    final minutes = (left.inSeconds / 60).ceil().clamp(1, 24 * 60);
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return h > 0 ? '${h}h ${m}m' : '${m}m';
  }
}
