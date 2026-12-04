import 'package:equatable/equatable.dart';
import 'package:tint_tangle/features/economy/economy_save.dart';
import 'package:tint_tangle/features/store/catalog/catalog.dart';

/// Where an item stands for this player (design §5).
enum ItemStatus { equipped, owned, buyable, cantAfford, locked }

/// An item's [status] plus, when [ItemStatus.locked], why: [level] to
/// clear, or the [source] it comes from (chest, achievement...).
class ItemState extends Equatable {
  const ItemState(this.status, {this.price, this.level, this.source});

  final ItemStatus status;

  /// Coins it costs, when it is sold for coins.
  final int? price;

  /// Level that must be cleared first.
  final int? level;

  /// Unlock rule type for items that are not sold (chest, achievement...).
  final String? source;

  bool get isOwned =>
      status == ItemStatus.equipped || status == ItemStatus.owned;

  @override
  List<Object?> get props => [status, price, level, source];
}

/// The id equipped in [slot]: the saved one when the catalog still has it,
/// else the slot's default. Matches what the game draws (LookResolver also
/// falls back to the default).
String? equippedId(Catalog catalog, EconomySave save, CatalogSlot slot) {
  final saved = save.equipped[slot.name];
  if (saved != null && catalog.byId(saved)?.slot == slot) return saved;
  return catalog.defaultFor(slot)?.id;
}

/// One pure function for every card, so the rules are unit-tested in one
/// place. [clearedLevel] is the highest level the player has finished.
ItemState itemState(
  CatalogItem item, {
  required Catalog catalog,
  required EconomySave save,
  required int clearedLevel,
}) {
  final price = Catalog.coinPrice(item);
  final owned = item.isDefault || save.owned.contains(item.id);
  if (owned && item.slot.isCosmetic) {
    return equippedId(catalog, save, item.slot) == item.id
        ? const ItemState(ItemStatus.equipped)
        : const ItemState(ItemStatus.owned);
  }
  for (final rule in item.unlock) {
    final min = rule.min;
    if (rule.type == 'level' && min != null && clearedLevel < min) {
      return ItemState(ItemStatus.locked, price: price, level: min);
    }
  }
  if (price == null) {
    final source = item.unlock
        .map((u) => u.type)
        .firstWhere((t) => t != 'level', orElse: () => 'level');
    return ItemState(ItemStatus.locked, source: source);
  }
  return ItemState(
    save.coins >= price ? ItemStatus.buyable : ItemStatus.cantAfford,
    price: price,
  );
}
