import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';

/// AdMob rewarded ads plus Google UMP consent.
///
/// The unit id comes from `--dart-define=ADMOB_REWARDED_ANDROID=...` and
/// defaults to Google's public TEST id, so a build without the define can
/// never serve real ads. Real ids live only in `config/prod.json` (ignored).
class AdMobAdsService implements AdsService {
  static const _unitId = String.fromEnvironment(
    'ADMOB_REWARDED_ANDROID',
    defaultValue: 'ca-app-pub-3940256099942544/5224354917',
  );

  static const _interstitialUnitId = String.fromEnvironment(
    'ADMOB_INTERSTITIAL_ANDROID',
    defaultValue: 'ca-app-pub-3940256099942544/1033173712',
  );

  InterstitialAd? _interstitial;
  bool _loadingInterstitial = false;
  RewardedAd? _ad;
  bool _loading = false;
  bool _started = false;

  @override
  Future<void> init() async {
    try {
      await _gatherConsent();
      if (!await ConsentInformation.instance.canRequestAds()) return;
      await MobileAds.instance.initialize();
      _started = true;
      _load();
      _loadInterstitial();
    } on Object catch (e) {
      debugPrint('Ads init failed: $e');
    }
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
    if (_loading || _ad != null || !_started) return;
    _loading = true;
    unawaited(
      RewardedAd.load(
        adUnitId: _unitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _ad = ad;
            _loading = false;
          },
          onAdFailedToLoad: (error) {
            debugPrint('Rewarded load failed: ${error.message}');
            _loading = false;
          },
        ),
      ),
    );
  }

  void _loadInterstitial() {
    if (_loadingInterstitial || _interstitial != null || !_started) return;
    _loadingInterstitial = true;
    unawaited(
      InterstitialAd.load(
        adUnitId: _interstitialUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _interstitial = ad;
            _loadingInterstitial = false;
          },
          onAdFailedToLoad: (error) {
            debugPrint('Interstitial load failed: ${error.message}');
            _loadingInterstitial = false;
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
  bool get interstitialReady => _interstitial != null;

  @override
  Future<void> showInterstitial() async {
    final ad = _interstitial;
    if (ad == null) {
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
  bool isReady(AdPlacement placement) => _ad != null;

  @override
  Future<bool> showRewarded(AdPlacement placement) async {
    final ad = _ad;
    if (ad == null) {
      _load();
      return false;
    }
    _ad = null;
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
