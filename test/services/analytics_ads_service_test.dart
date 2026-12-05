import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/services/ads/analytics_ads_service.dart';
import 'package:tint_tangle/services/analytics/analytics_service.dart';

void main() {
  late FakeAdsService inner;
  late FakeAnalyticsService analytics;
  late AnalyticsAdsService ads;

  setUp(() {
    inner = FakeAdsService();
    analytics = FakeAnalyticsService();
    ads = AnalyticsAdsService(inner, analytics);
  });

  test('a watched rewarded ad is logged as completed', () async {
    expect(await ads.showRewarded(AdPlacement.doubleOrder), isTrue);
    expect(analytics.events.single.name, AnalyticsEvents.rewardedAd);
    expect(analytics.events.single.params, {
      'placement': 'double_order',
      'result': 'completed',
    });
  });

  test('closed early and not loaded are told apart', () async {
    inner.grantsReward = false;
    expect(await ads.showRewarded(AdPlacement.freeHelper), isFalse);
    inner.ready = false;
    expect(await ads.showRewarded(AdPlacement.bonusCoins), isFalse);
    expect(
      [for (final e in analytics.events) e.params['result']],
      ['closed', 'unavailable'],
    );
  });

  test('interstitials are logged only when one was shown', () async {
    await ads.showInterstitial();
    inner.ready = false;
    await ads.showInterstitial();
    expect(analytics.names, [AnalyticsEvents.interstitialAd]);
    expect(inner.interstitialsShown, 1);
  });

  test('passes the rest through', () {
    expect(ads.isReady(AdPlacement.doubleReward), isTrue);
    expect(ads.interstitialReady, isTrue);
    ads.onResume();
    expect(inner.resumes, 1);
    expect(ads.readiness, same(inner.readiness));
  });
}
