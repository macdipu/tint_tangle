import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/economy/ledger_analytics.dart';
import 'package:tint_tangle/services/analytics/analytics_service.dart';

void main() {
  test(
    'every coin and item change becomes one event with its reason',
    () async {
      final analytics = FakeAnalyticsService();
      final ledger = Ledger(
        FakeEconomyRepository(500),
        onEvent: LedgerAnalytics.to(analytics),
      );
      await ledger.load();

      await ledger.earn(20, LedgerReason.levelWin);
      await ledger.spend(80, LedgerReason.hint);
      await ledger.buyHelper(HelperItem.hint, price: 80);
      await ledger.useItem(HelperItem.hint);
      await ledger.grantItem(HelperItem.hint, 1, LedgerReason.chest);
      await ledger.buyItem('bg.forest', price: 100);
      // Refused changes log nothing.
      await ledger.spend(1 << 20, LedgerReason.hint);
      await Future<void>.delayed(Duration.zero);

      expect(analytics.names, [
        AnalyticsEvents.coinEarn,
        AnalyticsEvents.coinSpend,
        AnalyticsEvents.coinSpend,
        AnalyticsEvents.itemUse,
        AnalyticsEvents.itemGrant,
        AnalyticsEvents.coinSpend,
      ]);
      expect(analytics.events.first.params, {
        'reason': LedgerReason.levelWin,
        'coins': 20,
        'balance': 520,
      });
      expect(analytics.events[2].params['item'], 'hint');
      expect(analytics.events.last.params['balance'], 520 - 80 - 80 - 100);
    },
  );
}
