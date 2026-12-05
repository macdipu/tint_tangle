import 'package:tint_tangle/features/economy/economy_save.dart';
import 'package:tint_tangle/features/store/catalog/catalog.dart';
import 'package:tint_tangle/features/store/item_state.dart';

/// Gentle pointers to the Store (design §8): a badge for looks the player
/// can now buy and has not looked at yet, and a win-screen note when a win
/// makes something affordable. Never a popup that blocks play.
abstract final class StoreNudge {
  /// TipsRepository id prefix for looks already seen in the Store.
  static const seenPrefix = 'store_seen:';

  /// Looks and bundles (not passes) the player can buy right now.
  static List<CatalogItem> affordable(
    Catalog catalog,
    EconomySave save, {
    required int clearedLevel,
  }) => [
    for (final item in catalog.items)
      if (!item.retired &&
          (item.slot.isCosmetic || item.slot == CatalogSlot.bundle) &&
          itemState(
                item,
                catalog: catalog,
                save: save,
                clearedLevel: clearedLevel,
              ).status ==
              ItemStatus.buyable)
        item,
  ];

  /// Items affordable with [save] that were not with [before] coins: what a
  /// win just made reachable. Cheapest first.
  static List<CatalogItem> newlyAffordable(
    Catalog catalog,
    EconomySave save, {
    required int before,
    required int clearedLevel,
  }) {
    final was = affordable(
      catalog,
      save.copyWith(coins: before),
      clearedLevel: clearedLevel,
    ).map((i) => i.id).toSet();
    return affordable(
      catalog,
      save,
      clearedLevel: clearedLevel,
    ).where((i) => !was.contains(i.id)).toList()..sort(
      (a, b) =>
          (Catalog.coinPrice(a) ?? 0).compareTo(Catalog.coinPrice(b) ?? 0),
    );
  }
}
