import 'package:tint_tangle/data/persistence/blob_store.dart';
import 'package:tint_tangle/features/economy/economy_save.dart';

/// Saved economy (coins, items, entitlements). Coins have no real-money
/// value (Play policy).
abstract interface class EconomyRepository {
  Future<EconomySave> load();
  Future<void> save(EconomySave save);
}

/// The economy blob in shared preferences, imported once from the old keys.
class PrefsEconomyRepository implements EconomyRepository {
  PrefsEconomyRepository(this._store);

  final BlobStore _store;

  @override
  Future<EconomySave> load() async {
    final blob = _store.read(EconomySave.spec);
    return blob == null ? EconomySave.fresh() : EconomySave.fromJson(blob);
  }

  @override
  Future<void> save(EconomySave save) =>
      _store.write(EconomySave.spec, save.toJson());
}

/// In-memory repository for tests.
class FakeEconomyRepository implements EconomyRepository {
  FakeEconomyRepository([int? coins])
    : saved = coins == null ? EconomySave.fresh() : EconomySave(coins: coins);

  EconomySave saved;
  int saves = 0;

  int get coins => saved.coins;
  set coins(int value) => saved = saved.copyWith(coins: value);

  @override
  Future<EconomySave> load() async => saved;

  @override
  Future<void> save(EconomySave save) async {
    saves++;
    saved = save;
  }
}
