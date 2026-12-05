/// Persists when Calm Hour ends (the app uses LedgerCalmStore).
abstract interface class CalmStore {
  int? get calmUntilMillis;

  /// End of a Calm Day pass, kept apart from Calm Hour so each can be
  /// clamped to its own length against clock rollback.
  int? get calmDayUntilMillis;
  Future<void> saveCalmUntil(int millis);
}

/// In-memory store for tests.
class FakeCalmStore implements CalmStore {
  @override
  int? calmUntilMillis;

  @override
  int? calmDayUntilMillis;

  @override
  Future<void> saveCalmUntil(int millis) async => calmUntilMillis = millis;
}

/// Decides whether a between-levels interstitial may show.
///
/// Rules (LEVEL_PLAN 5, PLAY_POLICY D): never before level 21, never in
/// Zen Mode or the Daily Challenge (callers simply do not ask), never
/// mid-play, at least [minLevelsBetween] levels and [minGap] apart, and not
/// during Calm Hour or Calm Day (bought with coins), not within
/// [rewardedGap] of a rewarded ad, and not after a level the player had
/// to restart 3+ times.
class InterstitialPolicy {
  InterstitialPolicy({
    this.store,
    DateTime Function()? clock,
    this.minLevelsBetween = 3,
    this.minGap = const Duration(seconds: 90),
    this.rewardedGap = const Duration(minutes: 3),
  }) : _clock = clock ?? DateTime.now;

  /// First level that may be preceded by an interstitial.
  static const firstAdLevel = 21;

  /// Calm Hour length.
  static const calmDuration = Duration(minutes: 60);

  /// Calm Day length: the longest ad break coins can buy (design D9).
  static const calmDayDuration = Duration(hours: 24);

  final CalmStore? store;
  final DateTime Function() _clock;
  final int minLevelsBetween;
  final Duration minGap;

  /// Quiet time after a rewarded ad (PLAY_POLICY_HOOKS_COIN_ECONOMY).
  final Duration rewardedGap;

  /// Restarts on a level that mark it as frustrating: no ad after it.
  static const frustratedRestarts = 3;

  DateTime? _lastShown;
  DateTime? _lastRewarded;
  int _levelsSinceAd = 0;

  /// Time left on a pass ending at [ms], or zero. Never more than [max]
  /// from now, so moving the clock back cannot stretch a pass.
  Duration _left(int? ms, Duration max) {
    if (ms == null) return Duration.zero;
    final left = DateTime.fromMillisecondsSinceEpoch(ms).difference(_clock());
    return left > Duration.zero && left <= max ? left : Duration.zero;
  }

  Duration get _calmLeft {
    final hour = _left(store?.calmUntilMillis, calmDuration);
    final day = _left(store?.calmDayUntilMillis, calmDayDuration);
    return hour > day ? hour : day;
  }

  /// A Calm Hour or Calm Day is running.
  bool get calmActive => _calmLeft > Duration.zero;

  /// Minutes of ad break left (0 when inactive).
  int get calmMinutesLeft => (_calmLeft.inSeconds + 59) ~/ 60;

  /// When a Calm Hour bought now would end (ms since epoch).
  int calmEndMillis() => _clock().add(calmDuration).millisecondsSinceEpoch;

  /// When a Calm Day bought now would end (ms since epoch).
  int calmDayEndMillis() =>
      _clock().add(calmDayDuration).millisecondsSinceEpoch;

  Future<void> startCalm() async {
    await store?.saveCalmUntil(calmEndMillis());
  }

  /// Call when a regular level is finished.
  void levelCompleted() => _levelsSinceAd++;

  /// Call after the player watched a rewarded ad.
  void rewardedShown() => _lastRewarded = _clock();

  /// May an interstitial show before [nextLevel] starts? [restarts] is how
  /// often the level just finished was restarted.
  bool canShow({required int nextLevel, int restarts = 0}) {
    if (nextLevel < firstAdLevel) return false;
    if (calmActive) return false;
    if (restarts >= frustratedRestarts) return false;
    final rewarded = _lastRewarded;
    if (rewarded != null && _clock().difference(rewarded) < rewardedGap) {
      return false;
    }
    if (_levelsSinceAd < minLevelsBetween) return false;
    final last = _lastShown;
    return last == null || _clock().difference(last) >= minGap;
  }

  /// Call after an interstitial was shown.
  void shown() {
    _lastShown = _clock();
    _levelsSinceAd = 0;
  }
}
