/// A background the player can buy with coins (no real money, ever).
class BackgroundItem {
  const BackgroundItem({
    required this.id,
    required this.name,
    required this.price,
  });

  final String id;
  final String name;
  final int price;

  String get asset => 'assets/images/backgrounds/bg_$id.png';

  /// Key in the Flame image cache (the cache prefix is assets/images/).
  String get flameKey => 'backgrounds/bg_$id.png';
}

/// Shop catalog. The cheapest item is reachable on day 2 (coin economy doc).
abstract final class Cosmetics {
  static const defaultBackgroundId = 'lab';

  static const backgrounds = <BackgroundItem>[
    BackgroundItem(id: 'lab', name: 'Alchemy Lab', price: 0),
    BackgroundItem(id: 'forest', name: 'Enchanted Forest', price: 500),
    BackgroundItem(id: 'ocean', name: 'Deep Ocean', price: 1000),
    BackgroundItem(id: 'sunset', name: 'Sunset Cellar', price: 1500),
  ];

  static BackgroundItem backgroundById(String id) => backgrounds.firstWhere(
    (b) => b.id == id,
    orElse: () => backgrounds.first,
  );
}
