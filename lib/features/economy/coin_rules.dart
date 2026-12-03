import 'package:tint_engine/tint_engine.dart';

/// Coin earn/spend numbers from docs/PLAY_POLICY_HOOKS_COIN_ECONOMY.md part D.
/// Kept pure so tuning (later via remote config) and tests are easy.
abstract final class CoinRules {
  static const starterCoins = 150;

  static const hintPrice = 60;
  static const extraBottlePrice = 120;
  static const undoPackPrice = 40;
  static const calmHourPrice = 300;

  static const baseLevelReward = 10;
  static const maxLevelReward = 30;
  static const starBonus = 5;
  static const bossBonus = 40;

  /// Coins for finishing [level] with [stars].
  ///
  /// The first clear pays in full. Replays only pay the extra stars, so
  /// repeating an easy level is not a coin farm.
  static int levelReward(int level, int stars, {required int previousStars}) {
    if (stars <= previousStars) return 0;
    if (previousStars > 0) return starBonus * (stars - previousStars);
    final base = (baseLevelReward + 2 * ((level - 1) ~/ 10)).clamp(
      baseLevelReward,
      maxLevelReward,
    );
    final boss = LevelCurve.slotFor(level) == LevelSlot.boss ? bossBonus : 0;
    return base + starBonus * stars + boss;
  }
}
