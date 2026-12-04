import 'dart:convert';

import 'package:flutter/services.dart';

/// Every economy number in one place (ADR-0003, D10): rewards, prices and
/// caps. Defaults live in `assets/config/economy.json`; Remote Config will
/// later override the same keys. Rules classes (CoinRules, DailyRules) read
/// [current] instead of constants, so balancing never needs a code change.
class EconomyConfig {
  const EconomyConfig({
    this.starterCoins = 150,
    this.hintPrice = 60,
    this.extraBottlePrice = 120,
    this.undoPackPrice = 40,
    this.calmHourPrice = 300,
    this.baseLevelReward = 10,
    this.maxLevelReward = 30,
    this.levelRewardStep = 2,
    this.starBonus = 5,
    this.bossBonus = 40,
    this.dailyChallengeReward = 100,
    this.bonusAdCoins = 50,
    this.bonusAdsPerDay = 5,
    this.calendarRewards = const [20, 30, 40, 60, 80, 100, 150],
  });

  /// Reads [json]; a missing or mistyped key keeps its default, so an old
  /// or partial config (or a bad remote value) can never break the game.
  factory EconomyConfig.fromJson(Map<String, Object?> json) {
    const d = EconomyConfig();
    int read(String key, int fallback) {
      final v = json[key];
      return v is int && v >= 0 ? v : fallback;
    }

    final calendar = json['calendarRewards'];
    return EconomyConfig(
      starterCoins: read('starterCoins', d.starterCoins),
      hintPrice: read('hintPrice', d.hintPrice),
      extraBottlePrice: read('extraBottlePrice', d.extraBottlePrice),
      undoPackPrice: read('undoPackPrice', d.undoPackPrice),
      calmHourPrice: read('calmHourPrice', d.calmHourPrice),
      baseLevelReward: read('baseLevelReward', d.baseLevelReward),
      maxLevelReward: read('maxLevelReward', d.maxLevelReward),
      levelRewardStep: read('levelRewardStep', d.levelRewardStep),
      starBonus: read('starBonus', d.starBonus),
      bossBonus: read('bossBonus', d.bossBonus),
      dailyChallengeReward: read(
        'dailyChallengeReward',
        d.dailyChallengeReward,
      ),
      bonusAdCoins: read('bonusAdCoins', d.bonusAdCoins),
      bonusAdsPerDay: read('bonusAdsPerDay', d.bonusAdsPerDay),
      calendarRewards:
          calendar is List &&
              calendar.isNotEmpty &&
              calendar.every((e) => e is int && e >= 0)
          ? List.unmodifiable(calendar.cast<int>())
          : d.calendarRewards,
    );
  }

  static const asset = 'assets/config/economy.json';

  /// The config in use. Defaults until [load] runs at launch.
  static EconomyConfig current = const EconomyConfig();

  /// Loads the bundled defaults into [current]. A missing or broken file
  /// keeps the built-in defaults.
  static Future<void> load([AssetBundle? bundle]) async {
    try {
      final text = await (bundle ?? rootBundle).loadString(asset);
      final json = jsonDecode(text);
      if (json is Map<String, Object?>) {
        current = EconomyConfig.fromJson(json);
      }
    } on Object {
      current = const EconomyConfig();
    }
  }

  /// Coins a new player starts with.
  final int starterCoins;

  final int hintPrice;
  final int extraBottlePrice;
  final int undoPackPrice;
  final int calmHourPrice;

  /// First-clear reward for level 1; grows by [levelRewardStep] every ten
  /// levels up to [maxLevelReward].
  final int baseLevelReward;
  final int maxLevelReward;
  final int levelRewardStep;

  /// Coins per star (also what a replay pays per new star).
  final int starBonus;

  /// Extra coins for a boss level's first clear.
  final int bossBonus;

  final int dailyChallengeReward;

  /// Shop rewarded ad: coins per ad and ads per day.
  final int bonusAdCoins;
  final int bonusAdsPerDay;

  /// Daily calendar stamps, day 1 to 7.
  final List<int> calendarRewards;
}
