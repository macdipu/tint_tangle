import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/store/catalog/catalog.dart';
import 'package:tint_tangle/features/store/cubit/look_cubit.dart';
import 'package:tint_tangle/features/store/cubit/store_cubit.dart';

import '../../../helpers/test_catalog.dart';

void main() {
  late FakeEconomyRepository repo;
  late Ledger ledger;
  late StoreCubit store;
  final catalog = testCatalog();
  final forest = catalog.byId('bg.forest')!;
  final calm = catalog.byId('pass.calm_hour')!;

  setUp(() async {
    repo = FakeEconomyRepository(1000);
    ledger = Ledger(repo);
    await ledger.load();
    store = StoreCubit(catalog: catalog, ledger: ledger);
  });

  tearDown(() => store.close());

  test('tabs are the cosmetic slots with items, then Helpers', () {
    expect(store.state.tabs, [
      CatalogSlot.jar,
      CatalogSlot.background,
      CatalogSlot.shelf,
      CatalogSlot.liquid,
      CatalogSlot.cork,
      CatalogSlot.pour,
      CatalogSlot.bundle,
      CatalogSlot.pass,
    ]);
    expect(store.state.tab, CatalogSlot.jar);
  });

  test('preview swaps only the previewed slot', () {
    expect(store.previewLook, Look.standard);
    store.preview(forest);
    expect(store.previewLook.backgroundKey, 'backgrounds/bg_forest.png');
    expect(store.previewLook.jar, Look.standard.jar);
    store.preview(calm);
    expect(store.state.previewId, 'bg.forest');
    store.selectTab(CatalogSlot.pass);
    expect(store.state.previewId, isNull);
  });

  test('buy debits, owns and equips in one write', () async {
    store.preview(forest);
    expect(await store.buy(forest), isTrue);
    expect(repo.saves, 1);
    expect(ledger.coins, 500);
    expect(ledger.save.equipped['background'], 'bg.forest');
    expect(store.state.previewId, isNull);
    expect(store.state.save, ledger.save);
  });

  test('buy fails without coins and passes are not items', () async {
    repo.coins = 100;
    await ledger.load();
    expect(await store.buy(forest), isFalse);
    expect(await store.buy(calm), isFalse);
    expect(ledger.save.owned, isEmpty);
  });

  test('equip needs ownership; reset keeps what is owned', () async {
    await store.equip(forest);
    expect(ledger.save.equipped, isEmpty);
    await store.buy(forest);
    await store.equip(catalog.byId('bg.lab')!);
    expect(ledger.save.equipped['background'], 'bg.lab');
    await store.resetLook();
    expect(ledger.save.equipped, isEmpty);
    expect(ledger.save.owned, {'bg.forest'});
  });

  test('LookCubit follows the ledger', () async {
    final look = LookCubit(ledger);
    addTearDown(look.close);
    await store.buy(forest);
    expect(look.state.backgroundKey, 'backgrounds/bg_forest.png');
    await store.resetLook();
    expect(look.state, Look.standard);
  });
}
