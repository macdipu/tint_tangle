import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/repositories/potion_shop_repository.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/potion_shop/cubit/potion_shop_state.dart';
import 'package:tint_tangle/features/potion_shop/potion_shop_rules.dart';
import 'package:tint_tangle/features/potion_shop/potion_shop_save.dart';

export 'potion_shop_state.dart';

/// The Potion Shop: level wins stock potions, customers' orders turn them
/// into coins, and the familiar grows with days played and gives a gift.
/// Coins and items go through the [Ledger] with a reason code.
class PotionShopCubit extends Cubit<PotionShopState> {
  PotionShopCubit(
    this._repo,
    this._ledger, {
    required this._highestLevel,
    DateTime Function()? clock,
    this.onServed,
  }) : _clock = clock ?? DateTime.now,
       super(const PotionShopState());

  final PotionShopRepository _repo;
  final Ledger _ledger;
  final int Function() _highestLevel;
  final DateTime Function() _clock;

  /// Told after each order is served (daily missions count them).
  final Future<void> Function()? onServed;

  Future<void> _write(PotionShopSave next) async {
    if (!isClosed) {
      emit(PotionShopState(save: next, todayKey: state.todayKey, loaded: true));
    }
    await _repo.save(next);
  }

  /// Loads the save and fills empty order slots when a restock is due.
  Future<void> load() async {
    final now = _clock();
    final saved = state.loaded ? state.save : await _repo.load();
    final next = PotionShopRules.restock(
      saved,
      nowMs: now.millisecondsSinceEpoch,
      highestLevel: _highestLevel(),
    );
    final todayKey = DailyRules.dateKey(now);
    if (!isClosed) {
      emit(PotionShopState(save: next, todayKey: todayKey, loaded: true));
    }
    if (next != saved) await _repo.save(next);
  }

  /// Stocks the potions a won level made and counts today as a day played
  /// for the familiar. Returns the potions made.
  Future<Map<int, int>> levelWon(LevelState board) async {
    if (!state.loaded) await load();
    final made = PotionShopRules.potionsFrom(board);
    final today = DailyRules.dateKey(_clock());
    final s = state.save;
    await _write(
      s.copyWith(
        potions: PotionShopRules.addPotions(s.potions, made),
        familiar: PotionShopRules.played(s.familiar, today),
      ),
    );
    return made;
  }

  /// Serves order [index] when the potions are there. Returns the coins
  /// paid (price plus tip), or 0.
  Future<int> serve(int index) async {
    final s = state.save;
    if (index < 0 || index >= s.orders.length) return 0;
    final order = s.orders[index];
    if (!s.canServe(order)) return 0;
    // Potions leave before coins arrive: a crash between the two writes can
    // lose one order's coins but never pays an order twice.
    await _write(
      s.copyWith(
        potions: PotionShopRules.takePotions(s.potions, order),
        orders: [...s.orders]..removeAt(index),
        ordersServed: s.ordersServed + 1,
        // A full shop has no restock pending; the 4 h start when a slot
        // first empties.
        lastRestockMs: s.orders.length >= PotionShopRules.maxOrders
            ? _clock().millisecondsSinceEpoch
            : null,
      ),
    );
    await _ledger.earn(order.payout, LedgerReason.potionOrder);
    await onServed?.call();
    return order.payout;
  }

  /// Swaps order [index] for a new one for coins. Returns whether it did.
  Future<bool> refresh(int index) async {
    final s = state.save;
    if (index < 0 || index >= s.orders.length) return false;
    if (!await _ledger.spend(
      PotionShopRules.refreshPrice,
      LedgerReason.orderRefresh,
    )) {
      return false;
    }
    final rng = Random(_clock().millisecondsSinceEpoch ^ s.ordersServed);
    final orders = [...s.orders];
    orders[index] = PotionShopRules.makeOrder(rng, _highestLevel());
    await _write(s.copyWith(orders: orders));
    return true;
  }

  /// Picks the familiar, once.
  Future<void> choose(FamiliarKind kind) async {
    final s = state.save;
    if (s.familiar.kind != null) return;
    await _write(s.copyWith(familiar: s.familiar.copyWith(kind: kind)));
  }

  /// Buys today's treat, which adds a hint to today's gift.
  Future<bool> feed() async {
    await load();
    if (!state.canFeed) return false;
    if (!await _ledger.spend(
      PotionShopRules.treatPrice,
      LedgerReason.familiarTreat,
    )) {
      return false;
    }
    final s = state.save;
    await _write(
      s.copyWith(familiar: s.familiar.copyWith(lastTreatKey: state.todayKey)),
    );
    return true;
  }

  /// Takes today's gift. Returns the coins paid (0 when not ready); a fed
  /// familiar also adds one hint to the inventory.
  Future<int> claimGift() async {
    await load();
    if (!state.giftReady) return 0;
    final fed = state.fedToday;
    final coins = PotionShopRules.giftCoins(state.familiar.daysPlayed);
    final s = state.save;
    await _write(
      s.copyWith(familiar: s.familiar.copyWith(lastGiftKey: state.todayKey)),
    );
    await _ledger.earn(coins, LedgerReason.familiarGift);
    if (fed) {
      await _ledger.grantItem(HelperItem.hint, 1, LedgerReason.familiarGift);
    }
    return coins;
  }
}
