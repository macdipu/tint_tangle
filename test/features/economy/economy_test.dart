import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';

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
      final cubit = EconomyCubit(FakeEconomyRepository());
      await cubit.load();
      expect(cubit.state, CoinRules.starterCoins);
    });

    test('earn adds and persists', () async {
      final repo = FakeEconomyRepository(0);
      final cubit = EconomyCubit(repo);
      await cubit.load();
      await cubit.earn(25);
      expect(cubit.state, 25);
      expect(repo.coins, 25);
    });

    test('trySpend refuses when short and never goes negative', () async {
      final repo = FakeEconomyRepository(50);
      final cubit = EconomyCubit(repo);
      await cubit.load();
      expect(await cubit.trySpend(60), isFalse);
      expect(cubit.state, 50);
      expect(await cubit.trySpend(50), isTrue);
      expect(cubit.state, 0);
      expect(repo.coins, 0);
    });
  });
}
