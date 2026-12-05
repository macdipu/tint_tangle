import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/features/economy/economy_save.dart';
import 'package:tint_tangle/features/economy/helper_item.dart';
import 'package:tint_tangle/features/economy/ledger_reason.dart';

export 'helper_item.dart';
export 'ledger_reason.dart';

/// One change the ledger made, for analytics. `coins` is the amount moved
/// (0 for item-only changes); `item` is set for items and purchases.
typedef LedgerEvent = ({
  String kind,
  String reason,
  int coins,
  int balance,
  String? item,
});

/// The `kind` values of a [LedgerEvent].
abstract final class LedgerEventKind {
  static const earn = 'earn';
  static const spend = 'spend';
  static const grant = 'grant';
  static const use = 'use';
}

/// The one place every coin, item and entitlement change goes through.
///
/// Changes apply in memory at once (so a second tap sees the new balance
/// before the first write finishes) and are saved in order, one write per
/// change. A purchase debits, grants and equips in that single write
/// (ADR-0003, D7), so a crash can never keep the coins and lose the item or
/// the other way round.
class Ledger extends ChangeNotifier {
  Ledger(this._repo, {this.onEvent});

  /// Told after every change (analytics). Never throws into the ledger.
  final void Function(LedgerEvent event)? onEvent;

  final EconomyRepository _repo;
  EconomySave _save = EconomySave.fresh();
  Future<void> _writes = Future.value();

  EconomySave get save => _save;
  int get coins => _save.coins;

  Future<void> load() async {
    _save = await _repo.load();
    notifyListeners();
  }

  void _emit(String kind, String reason, int coins, [String? item]) =>
      onEvent?.call((
        kind: kind,
        reason: reason,
        coins: coins,
        balance: _save.coins,
        item: item,
      ));

  Future<void> _commit(EconomySave next) {
    _save = next;
    notifyListeners();
    // Chained so writes land in the order the changes were made.
    return _writes = _writes.then((_) => _repo.save(next));
  }

  Map<String, LedgerStat> _stat(String reason, int amount) => {
    ..._save.stats,
    reason: (_save.stats[reason] ?? const LedgerStat()).add(amount),
  };

  Future<void> earn(int amount, String reason) async {
    if (amount <= 0) return;
    await _commit(
      _save.copyWith(coins: coins + amount, stats: _stat(reason, amount)),
    );
    _emit(LedgerEventKind.earn, reason, amount);
  }

  /// Spends [price] if the balance allows. Returns whether it did.
  Future<bool> spend(int price, String reason) async {
    if (price < 0 || price > coins) return false;
    await _commit(
      _save.copyWith(coins: coins - price, stats: _stat(reason, price)),
    );
    _emit(LedgerEventKind.spend, reason, price);
    return true;
  }

  /// Buys [itemId] for [price] and optionally equips it in [equipSlot], in
  /// one write. Owning it already costs nothing and returns true.
  Future<bool> buyItem(
    String itemId, {
    required int price,
    String? equipSlot,
  }) async {
    if (_save.owned.contains(itemId)) return true;
    if (price < 0 || price > coins) return false;
    await _commit(
      _save.copyWith(
        coins: coins - price,
        owned: {..._save.owned, itemId},
        equipped: equipSlot == null
            ? null
            : {..._save.equipped, equipSlot: itemId},
        stats: _stat(LedgerReason.buyItem, price),
      ),
    );
    _emit(LedgerEventKind.spend, LedgerReason.buyItem, price, itemId);
    return true;
  }

  /// Buys several items (a bundle) for [price] and equips [equip] (slot to
  /// item id), in one write.
  Future<bool> buyItems(
    Iterable<String> itemIds, {
    required int price,
    Map<String, String> equip = const {},
  }) async {
    if (price < 0 || price > coins) return false;
    await _commit(
      _save.copyWith(
        coins: coins - price,
        owned: {..._save.owned, ...itemIds},
        equipped: {..._save.equipped, ...equip},
        stats: _stat(LedgerReason.buyBundle, price),
      ),
    );
    _emit(LedgerEventKind.spend, LedgerReason.buyBundle, price);
    return true;
  }

  /// Buys a timed entitlement (an ad-free pass) ending at [untilMillis], in
  /// one write.
  Future<bool> buyEntitlement(
    String entitlement, {
    required int price,
    required int untilMillis,
    required String reason,
  }) async {
    if (price < 0 || price > coins) return false;
    await _commit(
      _save.copyWith(
        coins: coins - price,
        entitlements: {..._save.entitlements, entitlement: untilMillis},
        stats: _stat(reason, price),
      ),
    );
    _emit(LedgerEventKind.spend, reason, price, entitlement);
    return true;
  }

  /// Equips an owned item (or a default item, which everyone owns).
  Future<void> equip(String slot, String itemId) =>
      _commit(_save.copyWith(equipped: {..._save.equipped, slot: itemId}));

  /// Unequips every slot, so each falls back to its free default.
  Future<void> resetLook() => _commit(_save.copyWith(equipped: const {}));

  /// How many of [item] the player holds.
  int itemCount(HelperItem item) => _save.items[item.id] ?? 0;

  /// Adds [count] of [item] to the inventory (a gift or chest), logged under
  /// [reason] with no coins.
  Future<void> grantItem(HelperItem item, int count, String reason) async {
    if (count <= 0) return;
    await _commit(
      _save.copyWith(
        items: {..._save.items, item.id: itemCount(item) + count},
        stats: _stat(reason, 0),
      ),
    );
    _emit(LedgerEventKind.grant, reason, 0, item.id);
  }

  /// Uses one [item] from the inventory. Returns whether there was one.
  Future<bool> useItem(HelperItem item) async {
    final have = itemCount(item);
    if (have <= 0) return false;
    final items = {..._save.items};
    if (have == 1) {
      items.remove(item.id);
    } else {
      items[item.id] = have - 1;
    }
    await _commit(_save.copyWith(items: items));
    _emit(LedgerEventKind.use, item.id, 0, item.id);
    return true;
  }

  /// Buys [count] of [item] for [price] coins into the inventory, in one
  /// write.
  Future<bool> buyHelper(
    HelperItem item, {
    required int price,
    int count = 1,
  }) async {
    if (count <= 0 || price < 0 || price > coins) return false;
    await _commit(
      _save.copyWith(
        coins: coins - price,
        items: {..._save.items, item.id: itemCount(item) + count},
        stats: _stat(LedgerReason.buyHelper, price),
      ),
    );
    _emit(LedgerEventKind.spend, LedgerReason.buyHelper, price, item.id);
    return true;
  }

  int? entitlementUntil(String entitlement) => _save.entitlements[entitlement];

  Future<void> setEntitlement(String entitlement, int untilMillis) => _commit(
    _save.copyWith(
      entitlements: {..._save.entitlements, entitlement: untilMillis},
    ),
  );
}
