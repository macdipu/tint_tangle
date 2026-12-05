import 'package:flutter/foundation.dart';

/// Event names in one place so dashboards and code never drift apart.
abstract final class AnalyticsEvents {
  static const levelStart = 'level_start';
  static const levelComplete = 'level_complete';
  static const levelStuck = 'level_stuck';
  static const levelRestart = 'level_restart';

  /// Left a level from the pause sheet without winning.
  static const levelQuit = 'level_quit';
  static const helperUsed = 'helper_used';

  /// Level 2 won: the hand-held tutorial is over.
  static const tutorialComplete = 'tutorial_complete';
  static const dailyChallengeComplete = 'daily_challenge_complete';

  /// The router moved to a new screen (`screen`: its path pattern).
  static const screenView = 'screen_view';

  /// Logged by AnalyticsAdsService for every rewarded ad and interstitial.
  static const rewardedAd = 'rewarded_ad';
  static const interstitialAd = 'interstitial_ad';

  /// A save blob was unreadable and the previous copy (or nothing) was used.
  static const saveRecovered = 'save_recovered';

  /// Every coin or item change from the Ledger (design P7), with its
  /// reason code, so sources and sinks are measured in one place.
  static const coinEarn = 'coin_earn';
  static const coinSpend = 'coin_spend';
  static const itemGrant = 'item_grant';
  static const itemUse = 'item_use';
}

/// Product analytics behind an interface. Firebase Analytics plugs in here
/// once the owner adds `google-services.json`; until then dev builds use
/// [DebugAnalyticsService] and everything else uses [NoAnalyticsService].
///
/// Events carry no personal data: only level numbers, counts and item ids.
abstract interface class AnalyticsService {
  Future<void> log(String name, [Map<String, Object> params = const {}]);
}

/// Sends nothing (default when analytics is off).
class NoAnalyticsService implements AnalyticsService {
  const NoAnalyticsService();

  @override
  Future<void> log(
    String name, [
    Map<String, Object> params = const {},
  ]) async {}
}

/// Prints events to the debug console.
class DebugAnalyticsService implements AnalyticsService {
  const DebugAnalyticsService();

  @override
  Future<void> log(String name, [Map<String, Object> params = const {}]) async {
    debugPrint('analytics: $name $params');
  }
}

/// Test double that remembers events.
class FakeAnalyticsService implements AnalyticsService {
  final List<({String name, Map<String, Object> params})> events = [];

  @override
  Future<void> log(String name, [Map<String, Object> params = const {}]) async {
    events.add((name: name, params: params));
  }

  List<String> get names => [for (final e in events) e.name];
}
