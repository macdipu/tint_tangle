import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/features/economy/economy_config.dart';

/// Coin earn/spend rules (docs/PLAY_POLICY_HOOKS_COIN_ECONOMY.md part D).
/// Numbers come from [EconomyConfig.current] (ADR-0003, D10), so tuning
/// and later Remote Config never touch this code.
abstract final class CoinRules {
  static EconomyConfig get _c => EconomyConfig.current;

  static int get starterCoins => _c.starterCoins;

  static int get hintPrice => _c.hintPrice;
  static int get extraBottlePrice => _c.extraBottlePrice;
  static int get undoPackPrice => _c.undoPackPrice;
  static int get calmHourPrice => _c.calmHourPrice;
  static int get calmDayPrice => _c.calmDayPrice;
  static int get streakFreezePrice => _c.streakFreezePrice;

  static int get baseLevelReward => _c.baseLevelReward;
  static int get maxLevelReward => _c.maxLevelReward;
  static int get starBonus => _c.starBonus;
  static int get bossBonus => _c.bossBonus;

  /// Coins for finishing [level] with [stars].
  ///
  /// The first clear pays in full. Replays only pay the extra stars, so
  /// repeating an easy level is not a coin farm.
  static int levelReward(int level, int stars, {required int previousStars}) {
    if (stars <= previousStars) return 0;
    if (previousStars > 0) return starBonus * (stars - previousStars);
    final base = (baseLevelReward + _c.levelRewardStep * ((level - 1) ~/ 10))
        .clamp(baseLevelReward, maxLevelReward);
    final boss = LevelCurve.slotFor(level) == LevelSlot.boss ? bossBonus : 0;
    return base + starBonus * stars + boss;
  }
}
