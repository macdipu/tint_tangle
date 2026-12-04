import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:tint_tangle/features/economy/economy_config.dart';
import 'package:tint_tangle/features/store/catalog/catalog_item.dart';

export 'catalog_item.dart';

/// Every buyable or unlockable thing (ADR-0003, D1), read from
/// `assets/catalog/catalog.json`. Store, chests, achievements and asset_gen
/// all read this; no item is hardcoded in a widget.
class Catalog {
  Catalog({required this.version, required List<CatalogItem> items})
    : items = List.unmodifiable(items),
      _byId = {for (final i in items) i.id: i};

  factory Catalog.fromJson(Map<String, Object?> json) => Catalog(
    version: json['catalogVersion']! as int,
    items: [
      for (final i in json['items']! as List)
        CatalogItem.fromJson(i! as Map<String, Object?>),
    ],
  );

  static const asset = 'assets/catalog/catalog.json';

  static Future<Catalog> load([AssetBundle? bundle]) async {
    final text = await (bundle ?? rootBundle).loadString(asset);
    return Catalog.fromJson(jsonDecode(text) as Map<String, Object?>);
  }

  final int version;
  final List<CatalogItem> items;
  final Map<String, CatalogItem> _byId;

  CatalogItem? byId(String id) => _byId[id];

  /// Items of [slot] in display order, retired ones left out.
  List<CatalogItem> forSale(CatalogSlot slot) =>
      items.where((i) => i.slot == slot && !i.retired).toList()
        ..sort((a, b) => a.sort.compareTo(b.sort));

  /// The free item every player owns in [slot], if the slot has items.
  CatalogItem? defaultFor(CatalogSlot slot) {
    for (final i in items) {
      if (i.slot == slot && i.isDefault) return i;
    }
    return null;
  }

  /// Coins [item] costs now, or null when it is not sold for coins.
  static int? coinPrice(CatalogItem item, [EconomyConfig? config]) {
    final price = item.price;
    if (price == null || price.currency != 'coins') return null;
    if (price.amount != null) return price.amount;
    final c = config ?? EconomyConfig.current;
    return switch (price.configKey) {
      'calmHourPrice' => c.calmHourPrice,
      'undoPackPrice' => c.undoPackPrice,
      _ => null,
    };
  }
}
