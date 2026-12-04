import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/features/economy/economy_save.dart';
import 'package:tint_tangle/features/store/catalog/catalog.dart';
import 'package:tint_tangle/features/store/item_state.dart';

void main() {
  CatalogItem item(String id, {int? price, List<UnlockRule>? unlock}) =>
      CatalogItem(
        id: id,
        slot: CatalogSlot.background,
        name: 'store.$id',
        price: price == null ? null : Price(amount: price),
        unlock: unlock ?? const [UnlockRule('coins')],
      );

  final lab = item('bg.lab', unlock: const [UnlockRule('default')]);
  final forest = item('bg.forest', price: 500);
  final tower = item(
    'bg.tower',
    price: 300,
    unlock: const [UnlockRule('level', min: 30), UnlockRule('coins')],
  );
  final chest = item('bg.chest', unlock: const [UnlockRule('chest')]);
  final catalog = Catalog(version: 1, items: [lab, forest, tower, chest]);

  ItemState of(CatalogItem i, EconomySave save, {int cleared = 0}) =>
      itemState(i, catalog: catalog, save: save, clearedLevel: cleared);

  test('the default is equipped when nothing is', () {
    const save = EconomySave(coins: 0);
    expect(of(lab, save).status, ItemStatus.equipped);
    expect(equippedId(catalog, save, CatalogSlot.background), 'bg.lab');
  });

  test('an equipped item makes the default merely owned', () {
    const save = EconomySave(
      coins: 0,
      owned: {'bg.forest'},
      equipped: {'background': 'bg.forest'},
    );
    expect(of(forest, save).status, ItemStatus.equipped);
    expect(of(lab, save).status, ItemStatus.owned);
  });

  test('an unknown equipped id falls back to the default', () {
    const save = EconomySave(coins: 0, equipped: {'background': 'bg.gone'});
    expect(of(lab, save).status, ItemStatus.equipped);
  });

  test('price decides buyable or not', () {
    expect(
      of(forest, const EconomySave(coins: 500)),
      const ItemState(ItemStatus.buyable, price: 500),
    );
    expect(
      of(forest, const EconomySave(coins: 499)),
      const ItemState(ItemStatus.cantAfford, price: 500),
    );
  });

  test('a level rule locks until that level is cleared', () {
    const rich = EconomySave(coins: 9999);
    expect(
      of(tower, rich, cleared: 29),
      const ItemState(ItemStatus.locked, price: 300, level: 30),
    );
    expect(of(tower, rich, cleared: 30).status, ItemStatus.buyable);
  });

  test('items not sold for coins name their source', () {
    expect(
      of(chest, const EconomySave(coins: 9999)),
      const ItemState(ItemStatus.locked, source: 'chest'),
    );
    expect(
      of(chest, const EconomySave(coins: 0, owned: {'bg.chest'})).status,
      ItemStatus.owned,
    );
  });
}
