import 'package:shared_preferences/shared_preferences.dart';

/// Persists when Calm Hour ends.
abstract interface class CalmStore {
  int? get calmUntilMillis;
  Future<void> saveCalmUntil(int millis);
}

class PrefsCalmStore implements CalmStore {
  PrefsCalmStore(this._prefs);

  static const _key = 'calm_until_ms';

  final SharedPreferences _prefs;

  @override
  int? get calmUntilMillis => _prefs.getInt(_key);

  @override
  Future<void> saveCalmUntil(int millis) async {
    await _prefs.setInt(_key, millis);
  }
}

/// In-memory store for tests.
class FakeCalmStore implements CalmStore {
  @override
  int? calmUntilMillis;

  @override
  Future<void> saveCalmUntil(int millis) async => calmUntilMillis = millis;
}

/// Decides whether a between-levels interstitial may show.
///
/// Rules (LEVEL_PLAN 5, PLAY_POLICY D): never before level 21, never in
/// Zen Mode or the Daily Challenge (callers simply do not ask), never
/// mid-play, at least [minLevelsBetween] levels and [minGap] apart, and not
/// during Calm Hour (bought with coins), not within [rewardedGap] of a
/// rewarded ad, and not after a level the player had to restart 3+ times.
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

  DateTime? get calmUntil {
    final ms = store?.calmUntilMillis;
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// Active while the end time is ahead, but never longer than one Calm Hour
  /// from now, so moving the clock back cannot stretch it.
  bool get calmActive {
    final until = calmUntil;
    if (until == null) return false;
    final left = until.difference(_clock());
    return left > Duration.zero && left <= calmDuration;
  }

  /// Minutes of Calm Hour left (0 when inactive).
  int get calmMinutesLeft =>
      calmActive ? (calmUntil!.difference(_clock()).inSeconds + 59) ~/ 60 : 0;

  Future<void> startCalm() async {
    await store?.saveCalmUntil(
      _clock().add(calmDuration).millisecondsSinceEpoch,
    );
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
