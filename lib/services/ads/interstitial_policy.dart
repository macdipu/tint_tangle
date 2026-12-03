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
/// during Calm Hour (bought with coins).
class InterstitialPolicy {
  InterstitialPolicy({
    this.store,
    DateTime Function()? clock,
    this.minLevelsBetween = 3,
    this.minGap = const Duration(seconds: 90),
  }) : _clock = clock ?? DateTime.now;

  /// First level that may be preceded by an interstitial.
  static const firstAdLevel = 21;

  /// Calm Hour length.
  static const calmDuration = Duration(minutes: 60);

  final CalmStore? store;
  final DateTime Function() _clock;
  final int minLevelsBetween;
  final Duration minGap;

  DateTime? _lastShown;
  int _levelsSinceAd = 0;

  DateTime? get calmUntil {
    final ms = store?.calmUntilMillis;
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  bool get calmActive => calmUntil?.isAfter(_clock()) ?? false;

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

  /// May an interstitial show before [nextLevel] starts?
  bool canShow({required int nextLevel}) {
    if (nextLevel < firstAdLevel) return false;
    if (calmActive) return false;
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
