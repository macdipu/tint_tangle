import 'package:flutter/foundation.dart';

/// Where a rewarded ad is offered. Every one is opt-in; the player always
/// has a no-ad way forward (Play policy, LEVEL_PLAN section 5).
enum AdPlacement {
  /// Win screen: doubles the level's coins.
  doubleReward,

  /// Shop: a small coin bonus, capped per day.
  bonusCoins,

  /// Potion Shop: doubles a served order's coins.
  doubleOrder,

  /// In a level when short of coins: the helper (hint or extra bottle)
  /// for free. The coin price stays the no-ad way.
  freeHelper,
}

/// Rewarded ads behind an interface so tests and platforms without ads need
/// no SDK. Interstitials arrive later and never in levels 1-20, Zen Mode,
/// the Daily Challenge or mid-play.
abstract interface class AdsService {
  /// Collects consent (UMP) and starts the SDK. Safe to call once at launch.
  Future<void> init();

  /// Whether a rewarded ad can be shown right now.
  bool isReady(AdPlacement placement);

  /// Notifies when ad availability may have changed, so offers can appear
  /// as soon as an ad loads.
  Listenable get readiness;

  /// Call when the app returns to the foreground: retries a failed start
  /// and reloads missing or stale ads.
  void onResume();

  /// Whether the player must be able to reopen the consent form (EEA/UK).
  Future<bool> privacyOptionsRequired();

  /// Reopens the consent form so the player can change their choice.
  Future<void> showPrivacyOptions();

  /// Whether an interstitial is loaded. Callers must also pass
  /// `InterstitialPolicy`; this only says the SDK has one ready.
  bool get interstitialReady;

  /// Shows an interstitial between levels and completes when it closes.
  Future<void> showInterstitial();

  /// Shows a rewarded ad. Completes true only if the player earned the
  /// reward (watched to the end); false if closed early or unavailable.
  Future<bool> showRewarded(AdPlacement placement);
}

/// No ads: used on platforms without the SDK and when ads fail to start.
class NoAdsService implements AdsService {
  const NoAdsService();

  static final _never = ValueNotifier<int>(0);

  @override
  Future<void> init() async {}

  @override
  Listenable get readiness => _never;

  @override
  void onResume() {}

  @override
  bool isReady(AdPlacement placement) => false;

  @override
  Future<bool> privacyOptionsRequired() async => false;

  @override
  Future<void> showPrivacyOptions() async {}

  @override
  bool get interstitialReady => false;

  @override
  Future<void> showInterstitial() async {}

  @override
  Future<bool> showRewarded(AdPlacement placement) async => false;
}

/// Test double: pretends every ad is watched (or not, via [grantsReward]).
class FakeAdsService implements AdsService {
  FakeAdsService({this.ready = true, this.grantsReward = true});

  bool ready;
  bool grantsReward;
  final List<AdPlacement> shown = [];
  final ValueNotifier<int> _readiness = ValueNotifier(0);
  int resumes = 0;

  /// Tells listeners that [ready] changed, like an ad finishing loading.
  void announce() => _readiness.value++;

  @override
  Listenable get readiness => _readiness;

  @override
  void onResume() => resumes++;

  @override
  Future<void> init() async {}

  @override
  bool isReady(AdPlacement placement) => ready;

  @override
  Future<bool> privacyOptionsRequired() async => false;

  @override
  Future<void> showPrivacyOptions() async {}

  @override
  bool get interstitialReady => ready;

  int interstitialsShown = 0;

  @override
  Future<void> showInterstitial() async {
    if (ready) interstitialsShown++;
  }

  @override
  Future<bool> showRewarded(AdPlacement placement) async {
    if (!ready) return false;
    shown.add(placement);
    return grantsReward;
  }
}
