import 'package:equatable/equatable.dart';

/// Fixed slot list (ADR-0003, D3). Some are empty at launch; adding items
/// to them later needs no schema change. Never rename a value: its name is
/// stored in saves.
enum CatalogSlot {
  jar,
  background,
  shelf,
  liquid,
  cork,
  pour,
  sound,
  menuTheme,
  pass,
  bundle;

  /// Slots that hold one equipped look item each.
  bool get isCosmetic => switch (this) {
    pass || bundle => false,
    _ => true,
  };

  static CatalogSlot? byName(String name) {
    for (final s in values) {
      if (s.name == name) return s;
    }
    return null;
  }
}

/// A price object, not an int (D4): a second currency later is a new
/// [currency] value, not a migration. [configKey] names an EconomyConfig
/// field instead of a fixed [amount], so prices already tuned there (Calm
/// Hour) live in one place.
class Price extends Equatable {
  const Price({this.currency = 'coins', this.amount, this.configKey});

  factory Price.fromJson(Map<String, Object?> json) => Price(
    currency: json['currency'] as String? ?? 'coins',
    amount: json['amount'] as int?,
    configKey: json['config'] as String?,
  );

  final String currency;
  final int? amount;
  final String? configKey;

  @override
  List<Object?> get props => [currency, amount, configKey];
}

/// How an item becomes available (D5). An item may need several, e.g.
/// level 30 and coins.
class UnlockRule extends Equatable {
  const UnlockRule(this.type, {this.min});

  factory UnlockRule.fromJson(Map<String, Object?> json) =>
      UnlockRule(json['type']! as String, min: json['min'] as int?);

  /// default, coins, level, chest, achievement, streak or bundle.
  final String type;

  /// For `level`: the level that must be cleared first.
  final int? min;

  static const types = {
    'default',
    'coins',
    'level',
    'chest',
    'achievement',
    'streak',
    'bundle',
  };

  @override
  List<Object?> get props => [type, min];
}

/// A timed entitlement an item grants, e.g. no interstitials for 60 min.
class Grant extends Equatable {
  const Grant({required this.entitlement, required this.durationMinutes});

  factory Grant.fromJson(Map<String, Object?> json) => Grant(
    entitlement: json['entitlement']! as String,
    durationMinutes: json['durationMinutes']! as int,
  );

  final String entitlement;
  final int durationMinutes;

  @override
  List<Object?> get props => [entitlement, durationMinutes];
}

/// One row of the catalog (design §2). [id] is stable forever (D2): never
/// renamed or reused; a removed item is [retired] (still owned, not sold).
class CatalogItem extends Equatable {
  const CatalogItem({
    required this.id,
    required this.slot,
    required this.name,
    this.price,
    this.unlock = const [],
    this.assets = const {},
    this.sort = 0,
    this.retired = false,
    this.grants,
    this.contains = const [],
  });

  factory CatalogItem.fromJson(Map<String, Object?> json) {
    final slotName = json['slot']! as String;
    final slot = CatalogSlot.byName(slotName);
    if (slot == null) {
      throw FormatException('Unknown slot "$slotName" on ${json['id']}');
    }
    final price = json['price'];
    final grants = json['grants'];
    return CatalogItem(
      id: json['id']! as String,
      slot: slot,
      name: json['name']! as String,
      price: price is Map<String, Object?> ? Price.fromJson(price) : null,
      unlock: [
        for (final u in (json['unlock'] as List?) ?? const <Object?>[])
          UnlockRule.fromJson(u! as Map<String, Object?>),
      ],
      assets: {
        for (final e
            in ((json['assets'] as Map?) ?? const <String, Object?>{}).entries)
          e.key as String: e.value as String,
      },
      sort: json['sort'] as int? ?? 0,
      retired: json['retired'] as bool? ?? false,
      grants: grants is Map<String, Object?> ? Grant.fromJson(grants) : null,
      contains: [
        for (final c in (json['contains'] as List?) ?? const <Object?>[])
          c! as String,
      ],
    );
  }

  final String id;
  final CatalogSlot slot;

  /// Display-name key (an ARB key once strings move to ARB; M10).
  final String name;
  final Price? price;
  final List<UnlockRule> unlock;
  final Map<String, String> assets;
  final int sort;
  final bool retired;
  final Grant? grants;

  /// Item ids a bundle hands out.
  final List<String> contains;

  bool get isDefault => unlock.any((u) => u.type == 'default');

  @override
  List<Object?> get props => [
    id,
    slot,
    name,
    price,
    unlock,
    assets,
    sort,
    retired,
    grants,
    contains,
  ];
}
