import 'dart:async';

import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/services/analytics/analytics_service.dart';

/// Turns ledger changes into analytics events (design P7): one event per
/// coin or item change, named by kind and carrying the reason code.
abstract final class LedgerAnalytics {
  static void Function(LedgerEvent) to(AnalyticsService analytics) =>
      (e) => unawaited(
        analytics.log(_names[e.kind] ?? e.kind, {
          'reason': e.reason,
          'coins': e.coins,
          'balance': e.balance,
          'item': ?e.item,
        }),
      );

  static const Map<String, String> _names = {
    LedgerEventKind.earn: AnalyticsEvents.coinEarn,
    LedgerEventKind.spend: AnalyticsEvents.coinSpend,
    LedgerEventKind.grant: AnalyticsEvents.itemGrant,
    LedgerEventKind.use: AnalyticsEvents.itemUse,
  };
}
