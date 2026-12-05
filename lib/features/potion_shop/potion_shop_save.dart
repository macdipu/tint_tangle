import 'package:equatable/equatable.dart';
import 'package:tint_tangle/data/persistence/blob_store.dart';
import 'package:tint_tangle/features/potion_shop/familiar.dart';
import 'package:tint_tangle/features/potion_shop/potion_order.dart';

export 'familiar.dart';
export 'potion_order.dart';

/// The Potion Shop and its familiar, saved as one blob: potions made in
/// levels, waiting orders and when they were last restocked.
class PotionShopSave extends Equatable {
  const PotionShopSave({
    this.potions = const {},
    this.orders = const [],
    this.lastRestockMs = 0,
    this.ordersServed = 0,
    this.familiar = const FamiliarSave(),
  });

  factory PotionShopSave.fromJson(Map<String, Object?> json) => PotionShopSave(
    potions: {
      for (final e in ((json['potions'] as Map?) ?? const {}).entries)
        if (int.tryParse('${e.key}') != null &&
            e.value is int &&
            (e.value as int) > 0)
          int.parse('${e.key}'): e.value as int,
    },
    orders: [
      for (final o in (json['orders'] as List?) ?? const [])
        if (o is Map) PotionOrder.fromJson(o.cast<String, Object?>()),
    ],
    lastRestockMs: json['lastRestockMs'] as int? ?? 0,
    ordersServed: json['ordersServed'] as int? ?? 0,
    familiar: FamiliarSave.fromJson(json['familiar']),
  );

  static const spec = BlobSpec(key: 'potion_shop', version: 1);

  /// Liquid color id to potions held.
  final Map<int, int> potions;
  final List<PotionOrder> orders;
  final int lastRestockMs;
  final int ordersServed;
  final FamiliarSave familiar;

  int potionsOf(int color) => potions[color] ?? 0;

  bool canServe(PotionOrder order) =>
      order.wants.entries.every((e) => potionsOf(e.key) >= e.value);

  PotionShopSave copyWith({
    Map<int, int>? potions,
    List<PotionOrder>? orders,
    int? lastRestockMs,
    int? ordersServed,
    FamiliarSave? familiar,
  }) => PotionShopSave(
    potions: potions ?? this.potions,
    orders: orders ?? this.orders,
    lastRestockMs: lastRestockMs ?? this.lastRestockMs,
    ordersServed: ordersServed ?? this.ordersServed,
    familiar: familiar ?? this.familiar,
  );

  Map<String, Object?> toJson() => {
    'potions': {for (final e in potions.entries) '${e.key}': e.value},
    'orders': [for (final o in orders) o.toJson()],
    'lastRestockMs': lastRestockMs,
    'ordersServed': ordersServed,
    'familiar': familiar.toJson(),
  };

  @override
  List<Object?> get props => [
    potions,
    orders,
    lastRestockMs,
    ordersServed,
    familiar,
  ];
}
