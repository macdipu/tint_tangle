import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/features/economy/economy_save.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/game/flame/look/look.dart';
import 'package:tint_tangle/features/store/catalog/catalog.dart';
import 'package:tint_tangle/features/store/cubit/store_cubit.dart';
import 'package:tint_tangle/features/store/item_state.dart';

import '../../helpers/test_catalog.dart';

void main() {
  final catalog = testCatalog();
  final kit = catalog.byId('bundle.alchemist')!;

  ItemState of(EconomySave save, {int cleared = 0}) =>
      itemState(kit, catalog: catalog, save: save, clearedLevel: cleared);

  group('bundle price', () {
    test('the shipped kit costs less than its items one by one', () {
      final listed = bundleContents(
        catalog,
        kit,
      ).fold<int>(0, (sum, i) => sum + Catalog.coinPrice(i)!);
      expect(listed, 1800);
      expect(bundlePrice(catalog, const EconomySave(coins: 0), kit), 1350);
    });

    test('owned items come off the price, rounded to 10', () {
      // Owning the 600-coin tube leaves 1200 of 1800 listed: 1350 * 2/3.
      const save = EconomySave(coins: 0, owned: {'jar.tube'});
      expect(bundlePrice(catalog, save, kit), 900);
      const most = EconomySave(
        coins: 0,
        owned: {'jar.tube', 'liquid.luminous', 'cork.glass'},
      );
      // 300 of 1800 left: 225, rounded to 230.
      expect(bundlePrice(catalog, most, kit), 230);
    });

    test('state: buyable, cant afford, owned once every item is', () {
      expect(of(const EconomySave(coins: 1350)).status, ItemStatus.buyable);
      expect(of(const EconomySave(coins: 1349)).status, ItemStatus.cantAfford);
      expect(of(const EconomySave(coins: 1349)).price, 1350);
      const all = EconomySave(
        coins: 0,
        owned: {'jar.tube', 'shelf.wood', 'cork.glass', 'liquid.luminous'},
      );
      expect(of(all).status, ItemStatus.owned);
    });
  });

  group('buying a bundle', () {
    late FakeEconomyRepository repo;
    late Ledger ledger;
    late StoreCubit store;

    setUp(() async {
      repo = FakeEconomyRepository(2000);
      ledger = Ledger(repo);
      await ledger.load();
      store = StoreCubit(catalog: catalog, ledger: ledger);
    });

    tearDown(() => store.close());

    test('the preview wears every item in the bundle', () {
      store.preview(kit);
      final look = store.previewLook;
      expect(look.jar, JarSpec.tube);
      expect(look.shelf, ShelfStyle.wood);
      expect(look.cork, isA<GlassStopper>());
      expect(look.liquid, isA<LuminousLiquid>());
      expect(look.backgroundKey, Look.standard.backgroundKey);
    });

    test('grants, equips and debits in one write', () async {
      expect(await store.buy(kit), isTrue);
      expect(repo.saves, 1);
      expect(ledger.coins, 650);
      expect(ledger.save.owned, {
        'jar.tube',
        'shelf.wood',
        'cork.glass',
        'liquid.luminous',
      });
      expect(ledger.save.equipped, {
        'jar': 'jar.tube',
        'shelf': 'shelf.wood',
        'cork': 'cork.glass',
        'liquid': 'liquid.luminous',
      });
      expect(ledger.save.stats[LedgerReason.buyBundle]?.total, 1350);
      // Owning everything: buying again is free and writes nothing.
      expect(await store.buy(kit), isTrue);
      expect(repo.saves, 1);
    });

    test('a partly owned bundle charges only for the rest', () async {
      await ledger.buyItem('jar.tube', price: 600);
      expect(await store.buy(kit), isTrue);
      expect(ledger.coins, 2000 - 600 - 900);
    });

    test('fails without enough coins and changes nothing', () async {
      repo.coins = 1000;
      await ledger.load();
      expect(await store.buy(kit), isFalse);
      expect(ledger.coins, 1000);
      expect(ledger.save.owned, isEmpty);
    });

    test('equipping an owned bundle wears all of it', () async {
      await store.buy(kit);
      await store.resetLook();
      expect(ledger.save.equipped, isEmpty);
      await store.equip(kit);
      expect(ledger.save.equipped['jar'], 'jar.tube');
      expect(ledger.save.equipped['liquid'], 'liquid.luminous');
    });
  });
}
