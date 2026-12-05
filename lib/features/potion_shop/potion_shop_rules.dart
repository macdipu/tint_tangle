import 'dart:math';

import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/features/potion_shop/potion_shop_save.dart';

/// Potion Shop and familiar rules (PLAY_POLICY_HOOKS_COIN_ECONOMY, Hooks 1
/// and 2). Pure so tests and tuning are easy.
abstract final class PotionShopRules {
  /// Orders waiting at most, and how long until empty slots fill again.
  static const maxOrders = 3;
  static const restockEvery = Duration(hours: 4);

  /// Potions of one color held at most, so replays cannot hoard forever.
  static const maxPerColor = 99;

  /// Coins to swap a waiting order for a new one.
  static const refreshPrice = 30;

  /// Coins per potion in an order, plus a flat amount per order. With the
  /// tip an order pays about 20-80 (tuned by the economy simulation test).
  static const coinsPerPotion = 8;
  static const coinsPerOrder = 10;

  /// One treat a day; a fed familiar adds a hint to its gift.
  static const treatPrice = 25;

  /// Days played to reach each stage after the first.
  static const stageDays = [3, 7, 14];
  static const stageNames = ['Baby', 'Young', 'Grown', 'Elder'];

  /// One potion for every bottle that ends a level full of one color.
  static Map<int, int> potionsFrom(LevelState board) {
    final made = <int, int>{};
    for (final b in board.bottles) {
      if (b.layers.isEmpty || !b.isSolved) continue;
      final c = b.layers.first;
      made[c] = (made[c] ?? 0) + 1;
    }
    return made;
  }

  /// [held] plus [made], each color capped at [maxPerColor].
  static Map<int, int> addPotions(Map<int, int> held, Map<int, int> made) => {
    ...held,
    for (final e in made.entries)
      e.key: min(maxPerColor, (held[e.key] ?? 0) + e.value),
  };

  /// [held] minus what [order] wants. Call only when it can be served.
  static Map<int, int> takePotions(Map<int, int> held, PotionOrder order) {
    final next = {...held};
    for (final e in order.wants.entries) {
      final left = (next[e.key] ?? 0) - e.value;
      if (left > 0) {
        next[e.key] = left;
      } else {
        next.remove(e.key);
      }
    }
    return next;
  }

  /// Colors an order may ask for: the ones levels up to [highestLevel] use.
  static int colorsFor(int highestLevel) =>
      LevelCurve.paramsFor(max(1, highestLevel)).colors;

  static List<Customer> customersFor(int highestLevel) => [
    for (final c in Customer.values)
      if (highestLevel >= c.unlockLevel) c,
  ];

  /// A new order for a player whose highest cleared level is
  /// [highestLevel]. Bigger orders come later.
  static PotionOrder makeOrder(Random rng, int highestLevel) {
    final customers = customersFor(highestLevel);
    final customer = customers[rng.nextInt(customers.length)];
    final colors = colorsFor(highestLevel);
    final maxKinds = min(3, colors);
    final kinds = 1 + rng.nextInt(maxKinds);
    final picked = <int>{};
    while (picked.length < kinds) {
      picked.add(rng.nextInt(colors));
    }
    final perColor = highestLevel >= 20 ? 2 : 1;
    final wants = {for (final c in picked) c: 1 + rng.nextInt(perColor)};
    final count = wants.values.fold(0, (a, b) => a + b);
    return PotionOrder(
      customer: customer,
      wants: wants,
      coins: coinsPerOrder + coinsPerPotion * count,
    );
  }

  /// Fills empty order slots when [restockEvery] has passed since the last
  /// restock (or on the first visit). A clock moved back restocks nothing.
  static PotionShopSave restock(
    PotionShopSave save, {
    required int nowMs,
    required int highestLevel,
  }) {
    if (save.orders.length >= maxOrders) return save;
    final due =
        save.lastRestockMs == 0 ||
        nowMs - save.lastRestockMs >= restockEvery.inMilliseconds;
    if (!due) return save;
    final rng = Random(nowMs ^ save.ordersServed);
    return save.copyWith(
      orders: [
        ...save.orders,
        for (var i = save.orders.length; i < maxOrders; i++)
          makeOrder(rng, highestLevel),
      ],
      lastRestockMs: nowMs,
    );
  }

  /// When empty slots fill next, or null when none are empty.
  static DateTime? nextRestock(PotionShopSave save) {
    if (save.orders.length >= maxOrders) return null;
    return DateTime.fromMillisecondsSinceEpoch(
      save.lastRestockMs + restockEvery.inMilliseconds,
    );
  }

  static int stage(int daysPlayed) =>
      stageDays.where((d) => daysPlayed >= d).length;

  /// Coins in the daily gift: 20 for a baby up to 50 for an elder.
  static int giftCoins(int daysPlayed) => 20 + 10 * stage(daysPlayed);

  /// The device date is before a day already recorded: nothing daily
  /// unlocks until the real date catches up.
  static bool clockMovedBack(FamiliarSave f, int todayKey) =>
      todayKey < max(f.lastPlayKey, max(f.lastGiftKey, f.lastTreatKey));

  static bool giftReady(FamiliarSave f, int todayKey) =>
      f.kind != null &&
      !clockMovedBack(f, todayKey) &&
      todayKey > f.lastGiftKey;

  static bool canFeed(FamiliarSave f, int todayKey) =>
      f.kind != null &&
      !clockMovedBack(f, todayKey) &&
      todayKey > f.lastTreatKey &&
      // A treat after today's gift would boost nothing until tomorrow.
      todayKey > f.lastGiftKey;

  /// Counts [todayKey] as a day played, once.
  static FamiliarSave played(FamiliarSave f, int todayKey) {
    if (todayKey <= f.lastPlayKey) return f;
    return f.copyWith(daysPlayed: f.daysPlayed + 1, lastPlayKey: todayKey);
  }
}
