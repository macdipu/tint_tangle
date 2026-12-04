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

/// The catalog items [bundle] hands out, unknown ids left out.
List<CatalogItem> bundleContents(Catalog catalog, CatalogItem bundle) => [
  for (final id in bundle.contains) ?catalog.byId(id),
];

bool _ownedBy(EconomySave save, CatalogItem item) =>
    item.isDefault || save.owned.contains(item.id);

/// Coins [bundle] costs this player now: its catalog price scaled by the
/// listed value of the items not owned yet, so nobody pays twice for an
/// item (rounded to 10 coins). Null when it is not sold for coins.
int? bundlePrice(Catalog catalog, EconomySave save, CatalogItem bundle) {
  final price = Catalog.coinPrice(bundle);
  if (price == null) return null;
  var listed = 0;
  var missing = 0;
  for (final item in bundleContents(catalog, bundle)) {
    final value = Catalog.coinPrice(item) ?? 0;
    listed += value;
    if (!_ownedBy(save, item)) missing += value;
  }
  if (listed == 0 || missing == listed) return price;
  final scaled = (price * missing / listed / 10).round() * 10;
  return scaled < 10 ? 10 : scaled;
}

/// One pure function for every card, so the rules are unit-tested in one
/// place. [clearedLevel] is the highest level the player has finished.
ItemState itemState(
  CatalogItem item, {
  required Catalog catalog,
  required EconomySave save,
  required int clearedLevel,
}) {
  final isBundle = item.slot == CatalogSlot.bundle;
  final contents = isBundle ? bundleContents(catalog, item) : <CatalogItem>[];
  final price = isBundle
      ? bundlePrice(catalog, save, item)
      : Catalog.coinPrice(item);
  if (isBundle && contents.every((c) => _ownedBy(save, c))) {
    return const ItemState(ItemStatus.owned);
  }
  final owned = _ownedBy(save, item);
  if (owned && item.slot.isCosmetic) {
    return equippedId(catalog, save, item.slot) == item.id
        ? const ItemState(ItemStatus.equipped)
        : const ItemState(ItemStatus.owned);
  }
  // A bundle waits for the highest level any of its items needs.
  for (final rule in [...item.unlock, for (final c in contents) ...c.unlock]) {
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
