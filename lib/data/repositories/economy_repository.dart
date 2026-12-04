import 'package:shared_preferences/shared_preferences.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';

/// Saved coin balance. Coins have no real-money value (Play policy).
abstract interface class EconomyRepository {
  Future<int> loadCoins();
  Future<void> saveCoins(int coins);
}

class PrefsEconomyRepository implements EconomyRepository {
  PrefsEconomyRepository(this._prefs);

  static const _key = 'coins_v1';

  final SharedPreferences _prefs;

  @override
  Future<int> loadCoins() async =>
      _prefs.getInt(_key) ?? CoinRules.starterCoins;

  @override
  Future<void> saveCoins(int coins) async {
    await _prefs.setInt(_key, coins);
  }
}

/// In-memory repository for tests.
class FakeEconomyRepository implements EconomyRepository {
  FakeEconomyRepository([int? coins]) : coins = coins ?? CoinRules.starterCoins;

  int coins;

  @override
  Future<int> loadCoins() async => coins;

  @override
  Future<void> saveCoins(int value) async => coins = value;
}
