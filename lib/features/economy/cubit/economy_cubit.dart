import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/economy/helper_wallet.dart';
import 'package:tint_tangle/features/economy/ledger.dart';

/// Coin balance for widgets. State is just the number of coins; every
/// change goes through the [ledger] with a reason code.
class EconomyCubit extends Cubit<int> implements HelperWallet {
  EconomyCubit(this.ledger) : super(ledger.coins) {
    ledger.addListener(_sync);
  }

  final Ledger ledger;

  // The ledger notifies synchronously, so the balance shown changes in the
  // same frame as the change itself (the HUD counter relies on this).
  void _sync() {
    if (!isClosed && state != ledger.coins) emit(ledger.coins);
  }

  Future<void> load() => ledger.load();

  Future<void> earn(int amount, {required String reason}) =>
      ledger.earn(amount, reason);

  @override
  Future<void> refund(int amount) => ledger.earn(amount, LedgerReason.refund);

  @override
  Future<bool> tryUseItem(HelperItem item) => ledger.useItem(item);

  @override
  Future<void> returnItem(HelperItem item) =>
      ledger.grantItem(item, 1, LedgerReason.refund);

  /// Spends [price] if the balance allows. Returns whether it did.
  @override
  Future<bool> trySpend(int price, {required String reason}) =>
      ledger.spend(price, reason);

  @override
  Future<void> close() {
    ledger.removeListener(_sync);
    return super.close();
  }
}
