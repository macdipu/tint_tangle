import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/features/economy/economy_config.dart';
import 'package:tint_tangle/features/economy/economy_save.dart';
import 'package:tint_tangle/features/economy/ledger.dart';

void main() {
  tearDown(() => EconomyConfig.current = const EconomyConfig());

  group('HelperPrice', () {
    test('first use costs the base price', () {
      for (final item in HelperItem.values) {
        expect(item.priceFor(usedThisLevel: 0, restarts: 0), item.basePrice);
      }
    });

    test('each further use in a level costs 50% more of the base', () {
      const item = HelperItem.extraBottle;
      final base = item.basePrice;
      expect(item.priceFor(usedThisLevel: 1, restarts: 0), base * 3 ~/ 2);
      expect(item.priceFor(usedThisLevel: 2, restarts: 0), base * 2);
    });

    test('after three restarts help is 25% cheaper, rounded to 10', () {
      // Default hint price is 80.
      expect(HelperItem.hint.basePrice, 80);
      EconomyConfig.current = const EconomyConfig();
      expect(HelperItem.hint.priceFor(usedThisLevel: 0, restarts: 2), 80);
      expect(HelperItem.hint.priceFor(usedThisLevel: 0, restarts: 3), 60);
    });

    test('prices are never below 10', () {
      EconomyConfig.current = const EconomyConfig(
        undoPackPrice: 0,
        struggleDiscountPercent: 100,
      );
      expect(HelperItem.undoPack.priceFor(usedThisLevel: 0, restarts: 9), 10);
    });
  });

  group('Ledger inventory', () {
    late FakeEconomyRepository repo;
    late Ledger ledger;

    setUp(() async {
      repo = FakeEconomyRepository(500);
      ledger = Ledger(repo);
      await ledger.load();
    });

    test('buying a helper takes coins and adds it, in one write', () async {
      final before = repo.saves;
      expect(await ledger.buyHelper(HelperItem.hint, price: 80), isTrue);
      expect(ledger.coins, 420);
      expect(ledger.itemCount(HelperItem.hint), 1);
      expect(repo.saves, before + 1);
      expect(repo.saved.items, {'hint': 1});
    });

    test('cannot buy without the coins', () async {
      expect(await ledger.buyHelper(HelperItem.hint, price: 900), isFalse);
      expect(ledger.itemCount(HelperItem.hint), 0);
    });

    test('using takes one; using none fails', () async {
      await ledger.grantItem(HelperItem.undoPack, 2, LedgerReason.chest);
      expect(await ledger.useItem(HelperItem.undoPack), isTrue);
      expect(await ledger.useItem(HelperItem.undoPack), isTrue);
      expect(await ledger.useItem(HelperItem.undoPack), isFalse);
      expect(repo.saved.items, isEmpty);
    });

    test('the inventory survives a save and load', () {
      const save = EconomySave(coins: 1, items: {'extra_bottle': 3});
      expect(EconomySave.fromJson(save.toJson()), save);
    });

    test('an old save without items loads with none', () {
      final save = EconomySave.fromJson(const {'coins': 5});
      expect(save.items, isEmpty);
    });
  });
}
