/// Backoff for ad loads: one failed request (offline, no fill) must not
/// switch ads off for the rest of the session, but retrying in a tight loop
/// wastes battery and requests.
class AdRetry {
  AdRetry({
    this.first = const Duration(seconds: 10),
    this.max = const Duration(minutes: 5),
  });

  final Duration first;
  final Duration max;
  int _failures = 0;

  /// Delay before the next attempt after another failure: 10 s, 20 s,
  /// 40 s ... capped at [max].
  Duration nextDelay() {
    final delay = first * (1 << _failures.clamp(0, 10));
    _failures++;
    return delay > max ? max : delay;
  }

  /// Call when an ad loaded.
  void reset() => _failures = 0;
}

/// AdMob ads expire about an hour after loading; showing a stale one fails.
const adMaxAge = Duration(minutes: 55);

/// Whether an ad loaded at [loadedAt] is too old to show at [now].
bool adExpired(DateTime loadedAt, DateTime now) =>
    now.difference(loadedAt) >= adMaxAge;
