import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';

void main() {
  test('NoAdsService never shows anything', () async {
    const ads = NoAdsService();
    expect(ads.isReady(AdPlacement.doubleReward), isFalse);
    expect(await ads.showRewarded(AdPlacement.bonusCoins), isFalse);
  });

  test('FakeAdsService records shown placements and can refuse', () async {
    final ads = FakeAdsService();
    expect(await ads.showRewarded(AdPlacement.doubleReward), isTrue);
    expect(ads.shown, [AdPlacement.doubleReward]);

    ads.grantsReward = false;
    expect(await ads.showRewarded(AdPlacement.bonusCoins), isFalse);

    ads.ready = false;
    expect(ads.isReady(AdPlacement.bonusCoins), isFalse);
    expect(await ads.showRewarded(AdPlacement.bonusCoins), isFalse);
    expect(ads.shown, hasLength(2));
  });
}
