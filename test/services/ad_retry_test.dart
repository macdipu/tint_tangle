import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/services/ads/ad_retry.dart';

void main() {
  test('retry delay doubles and is capped', () {
    final retry = AdRetry();
    expect(retry.nextDelay(), const Duration(seconds: 10));
    expect(retry.nextDelay(), const Duration(seconds: 20));
    expect(retry.nextDelay(), const Duration(seconds: 40));
    for (var i = 0; i < 20; i++) {
      retry.nextDelay();
    }
    expect(retry.nextDelay(), const Duration(minutes: 5));
  });

  test('a successful load resets the backoff', () {
    final retry = AdRetry()
      ..nextDelay()
      ..nextDelay()
      ..reset();
    expect(retry.nextDelay(), const Duration(seconds: 10));
  });

  test('ads expire after 55 minutes', () {
    final loaded = DateTime(2026, 12, 4, 10);
    expect(adExpired(loaded, loaded.add(const Duration(minutes: 54))), false);
    expect(adExpired(loaded, loaded.add(const Duration(minutes: 55))), true);
  });
}
