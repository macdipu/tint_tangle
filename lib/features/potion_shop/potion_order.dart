import 'package:equatable/equatable.dart';

/// Who walks into the Potion Shop. Rarer customers come later and tip more.
///
/// [id] is stored in saves: never rename one.
enum Customer {
  farmer('farmer', 'Farmer', unlockLevel: 1, tipPercent: 10),
  knight('knight', 'Knight', unlockLevel: 1, tipPercent: 15),
  wizard('wizard', 'Wizard', unlockLevel: 10, tipPercent: 20),
  witch('witch', 'Witch', unlockLevel: 25, tipPercent: 30),
  dragon('dragon', 'Dragon', unlockLevel: 50, tipPercent: 50);

  Customer(
    this.id,
    this.title, {
    required this.unlockLevel,
    required this.tipPercent,
  });

  final String id;
  final String title;

  /// Highest cleared level needed before this customer can visit.
  final int unlockLevel;

  /// Tip on top of the order price.
  final int tipPercent;

  static Customer byId(String id) =>
      values.firstWhere((c) => c.id == id, orElse: () => farmer);
}

/// One waiting order: [wants] maps a liquid color id to how many potions of
/// it, and [coins] is the price before the tip.
class PotionOrder extends Equatable {
  const PotionOrder({
    required this.customer,
    required this.wants,
    required this.coins,
  });

  factory PotionOrder.fromJson(Map<String, Object?> json) => PotionOrder(
    customer: Customer.byId(json['customer'] as String? ?? ''),
    wants: {
      for (final e in ((json['wants'] as Map?) ?? const {}).entries)
        if (int.tryParse('${e.key}') != null && e.value is int)
          int.parse('${e.key}'): e.value as int,
    },
    coins: json['coins'] as int? ?? 0,
  );

  final Customer customer;
  final Map<int, int> wants;
  final int coins;

  int get tip => (coins * customer.tipPercent / 100).round();

  /// Price plus tip: what serving pays.
  int get payout => coins + tip;

  int get potionCount => wants.values.fold(0, (a, b) => a + b);

  Map<String, Object?> toJson() => {
    'customer': customer.id,
    'wants': {for (final e in wants.entries) '${e.key}': e.value},
    'coins': coins,
  };

  @override
  List<Object?> get props => [customer, wants, coins];
}
