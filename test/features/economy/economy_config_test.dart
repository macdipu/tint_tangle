import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/features/economy/economy_config.dart';

Map<String, Object?> _asset() =>
    jsonDecode(File(EconomyConfig.asset).readAsStringSync())
        as Map<String, Object?>;

void main() {
  tearDown(() => EconomyConfig.current = const EconomyConfig());

  test('the bundled file states every default, so the two never drift', () {
    final json = _asset();
    const d = EconomyConfig();
    expect(json, {
      'starterCoins': d.starterCoins,
      'hintPrice': d.hintPrice,
      'extraBottlePrice': d.extraBottlePrice,
      'undoPackPrice': d.undoPackPrice,
      'calmHourPrice': d.calmHourPrice,
      'calmDayPrice': d.calmDayPrice,
      'skipLevelPrice': d.skipLevelPrice,
      'skipsPerDay': d.skipsPerDay,
      'streakFreezePrice': d.streakFreezePrice,
      'baseLevelReward': d.baseLevelReward,
      'maxLevelReward': d.maxLevelReward,
      'levelRewardStep': d.levelRewardStep,
      'starBonus': d.starBonus,
      'bossBonus': d.bossBonus,
      'dailyChallengeReward': d.dailyChallengeReward,
      'bonusAdCoins': d.bonusAdCoins,
      'bonusAdsPerDay': d.bonusAdsPerDay,
      'calendarRewards': d.calendarRewards,
      'helperRepeatStepPercent': d.helperRepeatStepPercent,
      'struggleRestarts': d.struggleRestarts,
      'struggleDiscountPercent': d.struggleDiscountPercent,
    });
  });

  test('missing, negative or mistyped values keep their defaults', () {
    final c = EconomyConfig.fromJson({
      'hintPrice': 75,
      'starBonus': -3,
      'bossBonus': 'lots',
      'calendarRewards': [10, 'x'],
    });
    const d = EconomyConfig();
    expect(c.hintPrice, 75);
    expect(c.starBonus, d.starBonus);
    expect(c.bossBonus, d.bossBonus);
    expect(c.calendarRewards, d.calendarRewards);
    expect(c.extraBottlePrice, d.extraBottlePrice);
  });

  test('rules read the config in use', () {
    EconomyConfig.current = EconomyConfig.fromJson({
      'hintPrice': 99,
      'starBonus': 1,
      'baseLevelReward': 20,
      'maxLevelReward': 20,
      'bossBonus': 0,
      'dailyChallengeReward': 7,
      'calendarRewards': [1, 2],
    });
    expect(CoinRules.hintPrice, 99);
    expect(CoinRules.levelReward(1, 3, previousStars: 0), 23);
    expect(CoinRules.levelReward(1, 3, previousStars: 1), 2);
    expect(DailyRules.challengeReward, 7);
    expect(DailyRules.calendarReward(3), 2);
  });

  testWidgets('load replaces any earlier config with the bundled one', (
    tester,
  ) async {
    EconomyConfig.current = EconomyConfig.fromJson({'hintPrice': 1});
    await EconomyConfig.load();
    expect(EconomyConfig.current.hintPrice, const EconomyConfig().hintPrice);
  });
}
