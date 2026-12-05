import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/features/economy/economy_config.dart';

/// Helpers the player can hold for later (the helper inventory). Bought in
/// the Store or given by gifts and chests; a level uses one before it
/// charges coins.
///
/// [id] is stored in saves: never rename one.
enum HelperItem {
  hint('hint'),
  extraBottle('extra_bottle'),

  /// Five more undos in the current level.
  undoPack('undo_pack'),

  /// Keeps the Daily Challenge streak alive over one missed day; used up
  /// by itself when the next challenge is solved.
  streakFreeze('streak_freeze');

  HelperItem(this.id);

  final String id;

  /// Undos one [undoPack] adds.
  static const undosPerPack = 5;

  /// Coins for the first one in a level, from the economy config.
  int get basePrice => switch (this) {
    hint => CoinRules.hintPrice,
    extraBottle => CoinRules.extraBottlePrice,
    undoPack => CoinRules.undoPackPrice,
    streakFreeze => CoinRules.streakFreezePrice,
  };

  /// Most the player may hold, or null for no limit.
  int? get maxHeld => this == streakFreeze ? 2 : null;

  static HelperItem? byId(String id) {
    for (final i in values) {
      if (i.id == id) return i;
    }
    return null;
  }
}

/// What a helper costs right now in a level. Shown on the button and
/// charged by the bloc from the same numbers, so the tag never lies.
extension HelperPrice on HelperItem {
  /// [usedThisLevel] uses of this helper so far in the level (however they
  /// were paid) and [restarts] of the level.
  int priceFor({required int usedThisLevel, required int restarts}) {
    final c = EconomyConfig.current;
    var price =
        basePrice * (100 + c.helperRepeatStepPercent * usedThisLevel) / 100;
    if (c.struggleRestarts > 0 && restarts >= c.struggleRestarts) {
      price = price * (100 - c.struggleDiscountPercent) / 100;
    }
    // Round to 10 so prices stay readable.
    return ((price / 10).round() * 10).clamp(10, 1 << 30);
  }
}
