/// What the level bloc needs from the coin economy to sell helpers.
///
/// The bloc charges only once it knows a helper can be applied, and refunds
/// when the board changed while it was paying.
abstract interface class HelperWallet {
  /// Spends [price] if the balance allows. Returns whether it did.
  Future<bool> trySpend(int price, {required String reason});

  /// Gives back [amount] that was spent on a helper that could not be used.
  Future<void> refund(int amount);
}

/// Wallet with unlimited coins, for tests and previews.
class FreeWallet implements HelperWallet {
  const FreeWallet();

  @override
  Future<bool> trySpend(int price, {required String reason}) async => true;

  @override
  Future<void> refund(int amount) async {}
}

/// Wallet that records spending, for tests.
class FakeWallet implements HelperWallet {
  FakeWallet(this.coins);

  int coins;

  @override
  Future<bool> trySpend(int price, {required String reason}) async {
    if (price > coins) return false;
    coins -= price;
    return true;
  }

  @override
  Future<void> refund(int amount) async => coins += amount;
}
