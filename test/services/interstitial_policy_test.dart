import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/services/ads/interstitial_policy.dart';

void main() {
  late DateTime now;
  late FakeCalmStore store;
  late InterstitialPolicy policy;

  void finishLevels(int n) {
    for (var i = 0; i < n; i++) {
      policy.levelCompleted();
    }
  }

  setUp(() {
    now = DateTime(2026, 12, 4, 12);
    store = FakeCalmStore();
    policy = InterstitialPolicy(store: store, clock: () => now);
  });

  test('never before level 21', () {
    finishLevels(10);
    expect(policy.canShow(nextLevel: 20), isFalse);
    expect(policy.canShow(nextLevel: 21), isTrue);
  });

  test('needs 3 levels between ads', () {
    finishLevels(3);
    expect(policy.canShow(nextLevel: 30), isTrue);
    policy.shown();
    now = now.add(const Duration(minutes: 5));
    finishLevels(2);
    expect(policy.canShow(nextLevel: 33), isFalse);
    finishLevels(1);
    expect(policy.canShow(nextLevel: 34), isTrue);
  });

  test('needs 90 seconds between ads', () {
    finishLevels(3);
    policy.shown();
    finishLevels(3);
    now = now.add(const Duration(seconds: 60));
    expect(policy.canShow(nextLevel: 40), isFalse);
    now = now.add(const Duration(seconds: 31));
    expect(policy.canShow(nextLevel: 40), isTrue);
  });

  test('Calm Hour blocks ads for 60 minutes', () async {
    finishLevels(5);
    await policy.startCalm();
    expect(policy.calmActive, isTrue);
    expect(policy.canShow(nextLevel: 50), isFalse);
    expect(policy.calmMinutesLeft, 60);
    now = now.add(const Duration(minutes: 61));
    expect(policy.calmActive, isFalse);
    expect(policy.canShow(nextLevel: 50), isTrue);
  });

  void readyAfterThreeLevels() {
    policy
      ..levelCompleted()
      ..levelCompleted()
      ..levelCompleted();
  }

  test('no interstitial within 3 minutes of a rewarded ad', () {
    readyAfterThreeLevels();
    policy.rewardedShown();
    now = now.add(const Duration(minutes: 2));
    expect(policy.canShow(nextLevel: 50), isFalse);
    now = now.add(const Duration(minutes: 1));
    expect(policy.canShow(nextLevel: 50), isTrue);
  });

  test('no interstitial after a level restarted 3 times', () {
    readyAfterThreeLevels();
    expect(policy.canShow(nextLevel: 50, restarts: 2), isTrue);
    expect(policy.canShow(nextLevel: 50, restarts: 3), isFalse);
  });

  test('Calm Day blocks ads for 24 hours and is clamped too', () {
    store.calmDayUntilMillis = policy.calmDayEndMillis();
    expect(policy.calmActive, isTrue);
    expect(policy.calmMinutesLeft, 24 * 60);
    now = now.add(const Duration(hours: 23));
    expect(policy.calmActive, isTrue);
    now = now.add(const Duration(hours: 1, minutes: 1));
    expect(policy.calmActive, isFalse);
    store.calmDayUntilMillis = policy.calmDayEndMillis();
    now = now.subtract(const Duration(hours: 2));
    expect(policy.calmActive, isFalse, reason: 'clock moved back');
  });

  test('moving the clock back cannot stretch Calm Hour', () async {
    await policy.startCalm();
    now = now.subtract(const Duration(hours: 2));
    expect(policy.calmActive, isFalse);
  });
}
