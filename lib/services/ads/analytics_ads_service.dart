import 'package:flutter/foundation.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/services/analytics/analytics_service.dart';

/// Logs every ad shown through [inner], so ad numbers come from one place
/// instead of each caller remembering to log.
///
/// `rewarded_ad` carries the placement and a result: `completed` (reward
/// earned), `closed` (shown but closed early or failed) or `unavailable`
/// (nothing loaded). `interstitial_ad` is logged when one is shown.
class AnalyticsAdsService implements AdsService {
  AnalyticsAdsService(this.inner, this.analytics);

  final AdsService inner;
  final AnalyticsService analytics;

  @override
  Future<void> init() => inner.init();

  @override
  bool isReady(AdPlacement placement) => inner.isReady(placement);

  @override
  Listenable get readiness => inner.readiness;

  @override
  void onResume() => inner.onResume();

  @override
  Future<bool> privacyOptionsRequired() => inner.privacyOptionsRequired();

  @override
  Future<void> showPrivacyOptions() => inner.showPrivacyOptions();

  @override
  bool get interstitialReady => inner.interstitialReady;

  @override
  Future<void> showInterstitial() async {
    final ready = inner.interstitialReady;
    await inner.showInterstitial();
    if (ready) await analytics.log(AnalyticsEvents.interstitialAd);
  }

  @override
  Future<bool> showRewarded(AdPlacement placement) async {
    final ready = inner.isReady(placement);
    final earned = await inner.showRewarded(placement);
    await analytics.log(AnalyticsEvents.rewardedAd, {
      'placement': placement.analyticsName,
      'result': earned
          ? 'completed'
          : ready
          ? 'closed'
          : 'unavailable',
    });
    return earned;
  }
}

extension on AdPlacement {
  /// snake_case, matching the names already in dashboards.
  String get analyticsName => switch (this) {
    AdPlacement.doubleReward => 'double_reward',
    AdPlacement.bonusCoins => 'bonus_coins',
    AdPlacement.doubleOrder => 'double_order',
    AdPlacement.freeHelper => 'free_helper',
  };
}
