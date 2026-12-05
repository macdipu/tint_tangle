import 'package:equatable/equatable.dart';
import 'package:tint_tangle/features/potion_shop/potion_shop_rules.dart';
import 'package:tint_tangle/features/potion_shop/potion_shop_save.dart';

class PotionShopState extends Equatable {
  const PotionShopState({
    this.save = const PotionShopSave(),
    this.todayKey = 0,
    this.loaded = false,
  });

  final PotionShopSave save;

  /// yyyymmdd of today, for the familiar's daily gift and treat.
  final int todayKey;
  final bool loaded;

  FamiliarSave get familiar => save.familiar;
  int get stage => PotionShopRules.stage(familiar.daysPlayed);
  bool get giftReady => PotionShopRules.giftReady(familiar, todayKey);
  bool get canFeed => PotionShopRules.canFeed(familiar, todayKey);
  bool get fedToday => familiar.lastTreatKey == todayKey;

  /// Orders the player can serve right now, for a badge on the menu.
  int get servable => save.orders.where(save.canServe).length;

  @override
  List<Object?> get props => [save, todayKey, loaded];
}
