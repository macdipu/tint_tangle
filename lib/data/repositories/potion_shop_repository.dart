import 'package:tint_tangle/data/persistence/blob_store.dart';
import 'package:tint_tangle/features/potion_shop/potion_shop_save.dart';

/// Saved Potion Shop: potions, orders and the familiar.
abstract interface class PotionShopRepository {
  Future<PotionShopSave> load();
  Future<void> save(PotionShopSave save);
}

class PrefsPotionShopRepository implements PotionShopRepository {
  PrefsPotionShopRepository(this._store);

  final BlobStore _store;

  @override
  Future<PotionShopSave> load() async {
    final blob = _store.read(PotionShopSave.spec);
    return blob == null
        ? const PotionShopSave()
        : PotionShopSave.fromJson(blob);
  }

  @override
  Future<void> save(PotionShopSave save) =>
      _store.write(PotionShopSave.spec, save.toJson());
}

/// In-memory repository for tests.
class FakePotionShopRepository implements PotionShopRepository {
  FakePotionShopRepository([this.saved = const PotionShopSave()]);

  PotionShopSave saved;

  @override
  Future<PotionShopSave> load() async => saved;

  @override
  Future<void> save(PotionShopSave save) async => saved = save;
}
