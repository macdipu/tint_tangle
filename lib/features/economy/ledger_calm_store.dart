import 'package:tint_tangle/features/economy/economy_save.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/services/ads/interstitial_policy.dart';

/// Calm Hour and Calm Day live in the economy blob as the
/// `no_interstitials` and `no_interstitials_day` entitlements (ADR-0003,
/// D9); InterstitialPolicy reads them through here.
class LedgerCalmStore implements CalmStore {
  const LedgerCalmStore(this._ledger);

  final Ledger _ledger;

  @override
  int? get calmUntilMillis =>
      _ledger.entitlementUntil(EconomySave.noInterstitials);

  @override
  int? get calmDayUntilMillis =>
      _ledger.entitlementUntil(EconomySave.noInterstitialsDay);

  @override
  Future<void> saveCalmUntil(int millis) =>
      _ledger.setEntitlement(EconomySave.noInterstitials, millis);
}
