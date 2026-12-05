import 'package:tint_tangle/features/economy/helper_item.dart';

/// What the level bloc needs from the coin economy to sell helpers.
///
/// The bloc charges only once it knows a helper can be applied, and refunds
/// when the board changed while it was paying. A helper held in the
/// inventory is used before any coins are spent.
abstract interface class HelperWallet {
  /// Spends [price] if the balance allows. Returns whether it did.
  Future<bool> trySpend(int price, {required String reason});

  /// Gives back [amount] that was spent on a helper that could not be used.
  Future<void> refund(int amount);

  /// Uses one held [item]. Returns whether there was one.
  Future<bool> tryUseItem(HelperItem item);

  /// Puts back an [item] that was taken for a helper that could not be used.
  Future<void> returnItem(HelperItem item);
}

/// Wallet with unlimited coins, for tests and previews.
class FreeWallet implements HelperWallet {
  const FreeWallet();

  @override
  Future<bool> trySpend(int price, {required String reason}) async => true;

  @override
  Future<void> refund(int amount) async {}

  @override
  Future<bool> tryUseItem(HelperItem item) async => false;

  @override
  Future<void> returnItem(HelperItem item) async {}
}

/// Wallet that records spending and held items, for tests.
class FakeWallet implements HelperWallet {
  FakeWallet(this.coins, {Map<HelperItem, int>? items}) : items = {...?items};

  int coins;
  final Map<HelperItem, int> items;

  @override
  Future<bool> trySpend(int price, {required String reason}) async {
    if (price > coins) return false;
    coins -= price;
    return true;
  }

  @override
  Future<void> refund(int amount) async => coins += amount;

  @override
  Future<bool> tryUseItem(HelperItem item) async {
    final have = items[item] ?? 0;
    if (have <= 0) return false;
    items[item] = have - 1;
    return true;
  }

  @override
  Future<void> returnItem(HelperItem item) async =>
      items[item] = (items[item] ?? 0) + 1;
}
