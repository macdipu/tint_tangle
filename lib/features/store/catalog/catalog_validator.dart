import 'package:tint_tangle/features/store/catalog/catalog.dart';

/// Rules every catalog must pass (design §2). Pure: returns problems as
/// text so a test (and a debug build) can list them all at once. Asset
/// files are checked by the test through `assetExists`.
abstract final class CatalogValidator {
  /// Id prefix each slot uses, so ids read clearly in saves and logs.
  static const Map<CatalogSlot, String> prefixes = {
    CatalogSlot.jar: 'jar.',
    CatalogSlot.background: 'bg.',
    CatalogSlot.shelf: 'shelf.',
    CatalogSlot.liquid: 'liquid.',
    CatalogSlot.cork: 'cork.',
    CatalogSlot.pour: 'pour.',
    CatalogSlot.sound: 'sound.',
    CatalogSlot.menuTheme: 'menu.',
    CatalogSlot.pass: 'pass.',
    CatalogSlot.bundle: 'bundle.',
  };

  static List<String> validate(
    Catalog catalog, {
    bool Function(String path)? assetExists,
  }) {
    final problems = <String>[];
    final seen = <String>{};
    for (final item in catalog.items) {
      final id = item.id;
      if (!seen.add(id)) problems.add('$id: duplicate id');
      if (!id.startsWith(prefixes[item.slot]!)) {
        problems.add('$id: id must start with ${prefixes[item.slot]}');
      }
      if (item.name.isEmpty) problems.add('$id: empty name');
      for (final rule in item.unlock) {
        if (!UnlockRule.types.contains(rule.type)) {
          problems.add('$id: unknown unlock type ${rule.type}');
        }
        if (rule.type == 'level' && (rule.min ?? 0) < 1) {
          problems.add('$id: level unlock needs min >= 1');
        }
      }
      final sellsForCoins = item.unlock.any((u) => u.type == 'coins');
      final price = Catalog.coinPrice(item);
      if (sellsForCoins && (price == null || price <= 0)) {
        problems.add('$id: sold for coins but has no price > 0');
      }
      if (item.isDefault && item.price != null) {
        problems.add('$id: a default item must be free');
      }
      if (item.slot == CatalogSlot.pass && item.grants == null) {
        problems.add('$id: a pass must grant an entitlement');
      }
      if (item.grants case final g?) {
        // Coins only buy time-limited ad breaks, at most 24 h (D9, R1).
        if (g.durationMinutes <= 0 || g.durationMinutes > 24 * 60) {
          problems.add('$id: grant must last 1 min to 24 h');
        }
      }
      if (item.slot == CatalogSlot.bundle && item.contains.isEmpty) {
        problems.add('$id: empty bundle');
      }
      for (final path in item.assets.values) {
        if (assetExists != null && !assetExists(path)) {
          problems.add('$id: missing asset $path');
        }
      }
    }
    for (final item in catalog.items) {
      for (final c in item.contains) {
        if (catalog.byId(c) == null) {
          problems.add('${item.id}: bundle item $c does not exist');
        }
      }
    }
    for (final slot in CatalogSlot.values.where((s) => s.isCosmetic)) {
      final inSlot = catalog.items.where((i) => i.slot == slot);
      if (inSlot.isEmpty) continue;
      final defaults = inSlot.where((i) => i.isDefault).length;
      if (defaults != 1) {
        problems.add('${slot.name}: needs exactly one default, has $defaults');
      }
    }
    return problems;
  }
}
