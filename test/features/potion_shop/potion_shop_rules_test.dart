import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/features/potion_shop/potion_shop_rules.dart';
import 'package:tint_tangle/features/potion_shop/potion_shop_save.dart';

void main() {
  const hour = 3600 * 1000;

  group('potions', () {
    test('one per bottle that ends full of one color', () {
      final board = LevelState.fromLayers(const [
        [0, 0, 0, 0],
        [2, 2, 2, 2],
        [0, 0, 0, 0],
        [],
      ]);
      expect(PotionShopRules.potionsFrom(board), {0: 2, 2: 1});
    });

    test('adding caps each color', () {
      expect(PotionShopRules.addPotions({1: 98, 3: 2}, {1: 5, 4: 1}), {
        1: PotionShopRules.maxPerColor,
        3: 2,
        4: 1,
      });
    });

    test('taking removes what the order wants and drops empty colors', () {
      const order = PotionOrder(
        customer: Customer.farmer,
        wants: {0: 2, 1: 1},
        coins: 50,
      );
      expect(PotionShopRules.takePotions({0: 2, 1: 3}, order), {1: 2});
    });
  });

  group('orders', () {
    test('ask only for colors and customers the player has reached', () {
      for (var seed = 0; seed < 50; seed++) {
        final o = PotionShopRules.makeOrder(Random(seed), 5);
        expect(o.wants.keys.every((c) => c < 3), isTrue);
        expect(o.customer.unlockLevel, lessThanOrEqualTo(5));
        expect(
          o.coins,
          PotionShopRules.coinsPerOrder +
              PotionShopRules.coinsPerPotion * o.potionCount,
        );
      }
    });

    test('tip follows the customer', () {
      const o = PotionOrder(
        customer: Customer.dragon,
        wants: {0: 1},
        coins: 60,
      );
      expect(o.tip, 30);
      expect(o.payout, 90);
    });

    test('json round trip', () {
      const save = PotionShopSave(
        potions: {3: 4},
        orders: [
          PotionOrder(customer: Customer.witch, wants: {1: 2}, coins: 40),
        ],
        lastRestockMs: 99,
        ordersServed: 7,
        familiar: FamiliarSave(kind: FamiliarKind.fox, daysPlayed: 3),
      );
      expect(PotionShopSave.fromJson(save.toJson()), save);
    });
  });

  group('restock', () {
    test('a first visit fills every slot', () {
      final s = PotionShopRules.restock(
        const PotionShopSave(),
        nowMs: 10 * hour,
        highestLevel: 1,
      );
      expect(s.orders, hasLength(PotionShopRules.maxOrders));
      expect(s.lastRestockMs, 10 * hour);
    });

    test('empty slots wait 4 hours, then fill', () {
      const one = PotionOrder(
        customer: Customer.farmer,
        wants: {0: 1},
        coins: 30,
      );
      const save = PotionShopSave(orders: [one], lastRestockMs: 10 * hour);
      expect(
        PotionShopRules.restock(save, nowMs: 13 * hour, highestLevel: 1),
        save,
      );
      final later = PotionShopRules.restock(
        save,
        nowMs: 14 * hour,
        highestLevel: 1,
      );
      expect(later.orders, hasLength(3));
      expect(later.orders.first, one);
    });

    test('a clock moved back restocks nothing', () {
      const save = PotionShopSave(lastRestockMs: 10 * hour);
      expect(
        PotionShopRules.restock(save, nowMs: 2 * hour, highestLevel: 1),
        save,
      );
    });
  });

  group('familiar', () {
    test('grows with days played and never shrinks', () {
      expect(PotionShopRules.stage(0), 0);
      expect(PotionShopRules.stage(3), 1);
      expect(PotionShopRules.stage(7), 2);
      expect(PotionShopRules.stage(400), 3);
      expect(PotionShopRules.giftCoins(0), 20);
      expect(PotionShopRules.giftCoins(14), 50);
    });

    test('counts each day once', () {
      var f = const FamiliarSave(kind: FamiliarKind.owl);
      f = PotionShopRules.played(f, 20261201);
      f = PotionShopRules.played(f, 20261201);
      f = PotionShopRules.played(f, 20261205);
      expect(f.daysPlayed, 2);
    });

    test('gift once a day, nothing with the clock moved back', () {
      const f = FamiliarSave(kind: FamiliarKind.cat, lastGiftKey: 20261204);
      expect(PotionShopRules.giftReady(f, 20261204), isFalse);
      expect(PotionShopRules.giftReady(f, 20261205), isTrue);
      expect(PotionShopRules.giftReady(f, 20261101), isFalse);
      expect(
        PotionShopRules.giftReady(const FamiliarSave(), 20261205),
        isFalse,
        reason: 'no familiar picked yet',
      );
    });

    test('no treat after the gift is taken today', () {
      const f = FamiliarSave(kind: FamiliarKind.cat, lastGiftKey: 20261205);
      expect(PotionShopRules.canFeed(f, 20261205), isFalse);
      expect(PotionShopRules.canFeed(f, 20261206), isTrue);
    });
  });
}
