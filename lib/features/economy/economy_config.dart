import 'dart:convert';

import 'package:flutter/services.dart';

/// Every economy number in one place (ADR-0003, D10): rewards, prices and
/// caps. Defaults live in `assets/config/economy.json`; Remote Config will
/// later override the same keys. Rules classes (CoinRules, DailyRules) read
/// [current] instead of constants, so balancing never needs a code change.
class EconomyConfig {
  const EconomyConfig({
    this.starterCoins = 150,
    this.hintPrice = 80,
    this.extraBottlePrice = 160,
    this.undoPackPrice = 50,
    this.calmHourPrice = 400,
    this.calmDayPrice = 3000,
    this.skipLevelPrice = 500,
    this.skipsPerDay = 2,
    this.streakFreezePrice = 250,
    this.baseLevelReward = 8,
    this.maxLevelReward = 25,
    this.levelRewardStep = 2,
    this.starBonus = 4,
    this.bossBonus = 40,
    this.dailyChallengeReward = 100,
    this.bonusAdCoins = 60,
    this.bonusAdsPerDay = 6,
    this.calendarRewards = const [20, 30, 40, 60, 80, 100, 150],
    this.helperRepeatStepPercent = 50,
    this.struggleRestarts = 3,
    this.struggleDiscountPercent = 25,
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
      calmDayPrice: read('calmDayPrice', d.calmDayPrice),
      skipLevelPrice: read('skipLevelPrice', d.skipLevelPrice),
      skipsPerDay: read('skipsPerDay', d.skipsPerDay),
      streakFreezePrice: read('streakFreezePrice', d.streakFreezePrice),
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
      helperRepeatStepPercent: read(
        'helperRepeatStepPercent',
        d.helperRepeatStepPercent,
      ),
      struggleRestarts: read('struggleRestarts', d.struggleRestarts),
      struggleDiscountPercent: read(
        'struggleDiscountPercent',
        d.struggleDiscountPercent,
      ),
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

  /// 24 h without between-level ads. Priced so rewarded coins alone cannot
  /// keep it running every day.
  final int calmDayPrice;

  /// Skip a level (no stars), at most [skipsPerDay] a day.
  final int skipLevelPrice;
  final int skipsPerDay;

  /// Keeps the Daily Challenge streak over one missed day (hold 2 at most).
  final int streakFreezePrice;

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

  /// Each further use of the same helper in one level costs this much more
  /// (percent of the base price), so leaning on helpers gets dear while the
  /// free ad option stays the same. Resets every level.
  final int helperRepeatStepPercent;

  /// After this many restarts of a level, helpers there cost
  /// [struggleDiscountPercent] less: help is cheaper when it is needed most.
  final int struggleRestarts;
  final int struggleDiscountPercent;
}
