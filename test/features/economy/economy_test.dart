import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tint_tangle/data/persistence/blob_store.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/economy/economy_save.dart';
import 'package:tint_tangle/features/economy/ledger.dart';

void main() {
  group('CoinRules.levelReward', () {
    test('first clear: base + stars', () {
      expect(CoinRules.levelReward(1, 3, previousStars: 0), 10 + 15);
      expect(CoinRules.levelReward(1, 1, previousStars: 0), 10 + 5);
    });

    test('base grows 2 per 10 levels and caps at 30', () {
      expect(CoinRules.levelReward(21, 1, previousStars: 0), 14 + 5);
      expect(CoinRules.levelReward(299, 1, previousStars: 0), 30 + 5);
    });

    test('boss levels add the boss bonus', () {
      expect(CoinRules.levelReward(30, 2, previousStars: 0), 14 + 10 + 40);
    });

    test('replays pay only for extra stars', () {
      expect(CoinRules.levelReward(5, 3, previousStars: 3), 0);
      expect(CoinRules.levelReward(5, 2, previousStars: 3), 0);
      expect(CoinRules.levelReward(5, 3, previousStars: 1), 10);
    });
  });

  group('EconomyCubit', () {
    test('loads the starter balance', () async {
      final cubit = EconomyCubit(Ledger(FakeEconomyRepository()));
      await cubit.load();
      expect(cubit.state, CoinRules.starterCoins);
    });

    test('earn adds and persists', () async {
      final repo = FakeEconomyRepository(0);
      final cubit = EconomyCubit(Ledger(repo));
      await cubit.load();
      await cubit.earn(25, reason: LedgerReason.levelWin);
      expect(cubit.state, 25);
      expect(repo.coins, 25);
    });

    test('trySpend refuses when short and never goes negative', () async {
      final repo = FakeEconomyRepository(50);
      final cubit = EconomyCubit(Ledger(repo));
      await cubit.load();
      expect(await cubit.trySpend(60, reason: LedgerReason.hint), isFalse);
      expect(cubit.state, 50);
      expect(await cubit.trySpend(50, reason: LedgerReason.hint), isTrue);
      expect(cubit.state, 0);
      expect(repo.coins, 0);
    });

    test('the balance changes in the same frame as the ledger', () async {
      final ledger = Ledger(FakeEconomyRepository(10));
      await ledger.load();
      final cubit = EconomyCubit(ledger);
      final paid = ledger.earn(5, LedgerReason.levelWin);
      expect(cubit.state, 15); // before the write finished
      await paid;
      await cubit.close();
    });
  });

  group('Ledger', () {
    late FakeEconomyRepository repo;
    late Ledger ledger;

    setUp(() async {
      repo = FakeEconomyRepository(1000);
      ledger = Ledger(repo);
      await ledger.load();
    });

    test('counts every change per reason', () async {
      await ledger.earn(20, LedgerReason.levelWin);
      await ledger.earn(30, LedgerReason.levelWin);
      await ledger.spend(60, LedgerReason.hint);
      await ledger.earn(0, LedgerReason.levelWin);
      expect(
        repo.saved.stats[LedgerReason.levelWin],
        const LedgerStat(count: 2, total: 50),
      );
      expect(
        repo.saved.stats[LedgerReason.hint],
        const LedgerStat(count: 1, total: 60),
      );
    });

    test('a purchase is one write: debit, grant and equip together', () async {
      final before = repo.saves;
      expect(
        await ledger.buyItem('bg.forest', price: 500, equipSlot: 'background'),
        isTrue,
      );
      expect(repo.saves, before + 1);
      expect(repo.saved.coins, 500);
      expect(repo.saved.owned, {'bg.forest'});
      expect(repo.saved.equipped, {'background': 'bg.forest'});
      // Owned already: free and no write.
      expect(await ledger.buyItem('bg.forest', price: 500), isTrue);
      expect(repo.saves, before + 1);
      expect(await ledger.buyItem('bg.ocean', price: 5000), isFalse);
      expect(repo.saved.owned, {'bg.forest'});
    });

    test('a pass is one write with its expiry', () async {
      expect(
        await ledger.buyEntitlement(
          EconomySave.noInterstitials,
          price: 300,
          untilMillis: 99,
          reason: LedgerReason.calmHour,
        ),
        isTrue,
      );
      expect(repo.saved.coins, 700);
      expect(ledger.entitlementUntil(EconomySave.noInterstitials), 99);
    });

    test('two quick spends cannot both pass on one balance', () async {
      final results = await Future.wait([
        ledger.spend(600, LedgerReason.hint),
        ledger.spend(600, LedgerReason.hint),
      ]);
      expect(results, [true, false]);
      expect(repo.saved.coins, 400);
    });
  });

  group('economy blob', () {
    Future<SharedPreferences> prefs(Map<String, Object> values) async {
      SharedPreferences.setMockInitialValues(values);
      return await SharedPreferences.getInstance();
    }

    test('a fresh install starts with the starter coins', () async {
      final repo = PrefsEconomyRepository(BlobStore(await prefs({})));
      expect((await repo.load()).coins, CoinRules.starterCoins);
    });

    test(
      'players from before blobs keep coins, backgrounds and Calm Hour',
      () async {
        final p = await prefs({
          'coins_v1': 777,
          'owned_backgrounds': ['lab', 'forest'],
          'background': 'forest',
          'calm_until_ms': 12345,
        });
        final save = await PrefsEconomyRepository(BlobStore(p)).load();
        expect(save.coins, 777);
        expect(save.owned, {'bg.lab', 'bg.forest'});
        expect(save.equipped, {'background': 'bg.forest'});
        expect(save.entitlements, {EconomySave.noInterstitials: 12345});
      },
    );

    test('saves round-trip through the blob', () async {
      final repo = PrefsEconomyRepository(BlobStore(await prefs({})));
      const save = EconomySave(
        coins: 5,
        owned: {'bg.ocean'},
        equipped: {'background': 'bg.ocean'},
        entitlements: {'no_interstitials': 1},
        stats: {'hint': LedgerStat(count: 1, total: 60)},
      );
      await repo.save(save);
      expect(await repo.load(), save);
    });
  });
}
