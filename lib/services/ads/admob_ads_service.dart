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
