import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:tint_tangle/services/ads/ad_retry.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';

/// AdMob rewarded and interstitial ads plus Google UMP consent.
///
/// Unit ids come from `--dart-define=ADMOB_REWARDED_ANDROID=...` (and the
/// interstitial one) and default to Google's public TEST ids, so a build
/// without the defines can never serve real ads. Real ids live only in
/// `config/prod.json` (gitignored).
///
/// Loads retry with backoff after a failure, stale ads are replaced, and
/// [onResume] restarts everything that failed (for example a launch while
/// offline), so one bad request never disables ads for the session.
class AdMobAdsService implements AdsService {
  AdMobAdsService({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const _unitId = String.fromEnvironment(
    'ADMOB_REWARDED_ANDROID',
    defaultValue: 'ca-app-pub-3940256099942544/5224354917',
  );

  static const _interstitialUnitId = String.fromEnvironment(
    'ADMOB_INTERSTITIAL_ANDROID',
    defaultValue: 'ca-app-pub-3940256099942544/1033173712',
  );

  final DateTime Function() _clock;
  final ValueNotifier<int> _readiness = ValueNotifier(0);

  InterstitialAd? _interstitial;
  DateTime? _interstitialAt;
  bool _loadingInterstitial = false;
  final AdRetry _interstitialRetry = AdRetry();
  Timer? _interstitialTimer;

  RewardedAd? _ad;
  DateTime? _adAt;
  bool _loading = false;
  final AdRetry _retry = AdRetry();
  Timer? _timer;

  bool _started = false;
  bool _starting = false;

  @override
  Listenable get readiness => _readiness;

  void _changed() => _readiness.value++;

  @override
  Future<void> init() async {
    if (_started || _starting) return;
    _starting = true;
    try {
      await _gatherConsent();
      if (!await ConsentInformation.instance.canRequestAds()) return;
      await MobileAds.instance.initialize();
      // Casual puzzle rated for everyone: keep ads family friendly.
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(maxAdContentRating: MaxAdContentRating.pg),
      );
      _started = true;
      _load();
      _loadInterstitial();
    } on Object catch (e) {
      debugPrint('Ads init failed: $e');
    } finally {
      _starting = false;
    }
  }

  @override
  void onResume() {
    if (!_started) {
      unawaited(init());
      return;
    }
    _load();
    _loadInterstitial();
  }

  /// Shows the consent form when the player's region requires one.
  Future<void> _gatherConsent() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((error) {
          if (error != null) debugPrint('Consent form: ${error.message}');
          if (!done.isCompleted) done.complete();
        });
      },
      (error) {
        debugPrint('Consent info: ${error.message}');
        if (!done.isCompleted) done.complete();
      },
    );
    return done.future;
  }

  void _load() {
    if (_loading || !_started) return;
    final current = _ad;
    if (current != null) {
      if (!adExpired(_adAt!, _clock())) return;
      _ad = null;
      unawaited(current.dispose());
      _changed();
    }
    _timer?.cancel();
    _loading = true;
    unawaited(
      RewardedAd.load(
        adUnitId: _unitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _ad = ad;
            _adAt = _clock();
            _loading = false;
            _retry.reset();
            _changed();
          },
          onAdFailedToLoad: (error) {
            debugPrint('Rewarded load failed: ${error.message}');
            _loading = false;
            _timer = Timer(_retry.nextDelay(), _load);
          },
        ),
      ),
    );
  }

  void _loadInterstitial() {
    if (_loadingInterstitial || !_started) return;
    final current = _interstitial;
    if (current != null) {
      if (!adExpired(_interstitialAt!, _clock())) return;
      _interstitial = null;
      unawaited(current.dispose());
    }
    _interstitialTimer?.cancel();
    _loadingInterstitial = true;
    unawaited(
      InterstitialAd.load(
        adUnitId: _interstitialUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _interstitial = ad;
            _interstitialAt = _clock();
            _loadingInterstitial = false;
            _interstitialRetry.reset();
          },
          onAdFailedToLoad: (error) {
            debugPrint('Interstitial load failed: ${error.message}');
            _loadingInterstitial = false;
            _interstitialTimer = Timer(
              _interstitialRetry.nextDelay(),
              _loadInterstitial,
            );
          },
        ),
      ),
    );
  }

  @override
  Future<bool> privacyOptionsRequired() async {
    try {
      return await ConsentInformation.instance
              .getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> showPrivacyOptions() {
    final done = Completer<void>();
    unawaited(
      ConsentForm.showPrivacyOptionsForm((error) {
        if (error != null) debugPrint('Privacy options: ${error.message}');
        if (!done.isCompleted) done.complete();
      }),
    );
    return done.future;
  }

  @override
  bool get interstitialReady =>
      _interstitial != null && !adExpired(_interstitialAt!, _clock());

  @override
  Future<void> showInterstitial() async {
    final ad = _interstitial;
    if (ad == null || !interstitialReady) {
      _loadInterstitial();
      return;
    }
    _interstitial = null;
    final closed = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        unawaited(ad.dispose());
        _loadInterstitial();
        if (!closed.isCompleted) closed.complete();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        unawaited(ad.dispose());
        _loadInterstitial();
        if (!closed.isCompleted) closed.complete();
      },
    );
    await ad.show();
    await closed.future;
  }

  @override
  bool isReady(AdPlacement placement) =>
      _ad != null && !adExpired(_adAt!, _clock());

  @override
  Future<bool> showRewarded(AdPlacement placement) async {
    final ad = _ad;
    if (ad == null || !isReady(placement)) {
      _load();
      return false;
    }
    _ad = null;
    _changed();
    final result = Completer<bool>();
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        unawaited(ad.dispose());
        _load();
        if (!result.isCompleted) result.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        unawaited(ad.dispose());
        _load();
        if (!result.isCompleted) result.complete(false);
      },
    );
    await ad.show(onUserEarnedReward: (_, _) => earned = true);
    return await result.future;
  }
}
