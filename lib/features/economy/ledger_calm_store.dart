import 'package:tint_tangle/features/economy/economy_save.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/services/ads/interstitial_policy.dart';

/// Calm Hour lives in the economy blob as the `no_interstitials`
/// entitlement (ADR-0003, D9); InterstitialPolicy reads it through here.
class LedgerCalmStore implements CalmStore {
  const LedgerCalmStore(this._ledger);

  final Ledger _ledger;

  @override
  int? get calmUntilMillis =>
      _ledger.entitlementUntil(EconomySave.noInterstitials);

  @override
  Future<void> saveCalmUntil(int millis) =>
      _ledger.setEntitlement(EconomySave.noInterstitials, millis);
}
