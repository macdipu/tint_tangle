import 'package:flutter_test/flutter_test.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/data/repositories/potion_shop_repository.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/potion_shop/cubit/potion_shop_cubit.dart';
import 'package:tint_tangle/features/potion_shop/potion_shop_rules.dart';
import 'package:tint_tangle/features/potion_shop/potion_shop_save.dart';

void main() {
  late FakePotionShopRepository repo;
  late Ledger ledger;
  late DateTime now;

  PotionShopCubit make() =>
      PotionShopCubit(repo, ledger, highestLevel: () => 5, clock: () => now);

  const order = PotionOrder(
    customer: Customer.knight,
    wants: {0: 2},
    coins: 40,
  );

  setUp(() async {
    now = DateTime(2026, 12, 5, 10);
    ledger = Ledger(FakeEconomyRepository(100));
    await ledger.load();
    repo = FakePotionShopRepository(
      PotionShopSave(
        orders: const [order, order, order],
        lastRestockMs: now.millisecondsSinceEpoch,
      ),
    );
  });

  test('a won level stocks potions and wakes the familiar', () async {
    final cubit = make();
    await cubit.load();
    final made = await cubit.levelWon(
      LevelState.fromLayers(const [
        [0, 0, 0, 0],
        [0, 0, 0, 0],
        [],
      ]),
    );
    expect(made, {0: 2});
    expect(repo.saved.potions, {0: 2});
    expect(repo.saved.familiar.daysPlayed, 1);
  });

  test('serving pays price plus tip once and starts the restock', () async {
    repo.saved = repo.saved.copyWith(potions: {0: 3}, lastRestockMs: 1);
    final cubit = make();
    await cubit.load();
    expect(await cubit.serve(0), order.payout);
    expect(ledger.coins, 100 + order.payout);
    expect(repo.saved.potions, {0: 1});
    expect(repo.saved.orders, hasLength(2));
    expect(repo.saved.lastRestockMs, now.millisecondsSinceEpoch);
    expect(await cubit.serve(0), 0, reason: 'only 1 potion left');
    expect(ledger.save.stats[LedgerReason.potionOrder]?.count, 1);
  });

  test('the empty slot refills 4 hours later', () async {
    repo.saved = repo.saved.copyWith(potions: {0: 2});
    final cubit = make();
    await cubit.load();
    await cubit.serve(0);
    now = now.add(PotionShopRules.restockEvery);
    await cubit.load();
    expect(cubit.state.save.orders, hasLength(3));
  });

  test('swap costs coins and replaces the order', () async {
    final cubit = make();
    await cubit.load();
    expect(await cubit.refresh(1), isTrue);
    expect(ledger.coins, 100 - PotionShopRules.refreshPrice);
    expect(repo.saved.orders, hasLength(3));
    ledger = Ledger(FakeEconomyRepository(0));
    await ledger.load();
    final poor = make();
    await poor.load();
    expect(await poor.refresh(0), isFalse);
  });

  test('a fed familiar adds a hint to the gift, once a day', () async {
    final cubit = make();
    await cubit.load();
    await cubit.choose(FamiliarKind.slime);
    await cubit.choose(FamiliarKind.owl);
    expect(cubit.state.familiar.kind, FamiliarKind.slime);

    expect(await cubit.feed(), isTrue);
    expect(ledger.coins, 100 - PotionShopRules.treatPrice);
    expect(await cubit.feed(), isFalse, reason: 'one treat a day');

    expect(await cubit.claimGift(), PotionShopRules.giftCoins(0));
    expect(ledger.itemCount(HelperItem.hint), 1);
    expect(await cubit.claimGift(), 0);

    now = now.add(const Duration(days: 1));
    expect(await cubit.claimGift(), PotionShopRules.giftCoins(0));
    expect(ledger.itemCount(HelperItem.hint), 1, reason: 'not fed today');
  });
}
