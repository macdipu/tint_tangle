import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/economy/economy_save.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/shop/cosmetics.dart';
import 'package:tint_tangle/features/shop/cosmetics_save.dart';

export 'package:tint_tangle/features/shop/cosmetics_save.dart';

/// What the player owns and has equipped, read from the [Ledger]. Buying
/// debits, grants and equips in one ledger write, and coins can never go
/// negative.
class CosmeticsCubit extends Cubit<CosmeticsSave> {
  CosmeticsCubit(this._ledger) : super(_fromSave(_ledger.save)) {
    _ledger.addListener(_sync);
  }

  final Ledger _ledger;

  static const _slot = 'background';
  static const _prefix = 'bg.';

  static CosmeticsSave _fromSave(EconomySave save) {
    final equipped = save.equipped[_slot];
    return CosmeticsSave(
      ownedBackgrounds: {
        Cosmetics.defaultBackgroundId,
        for (final id in save.owned)
          if (id.startsWith(_prefix)) id.substring(_prefix.length),
      },
      background: equipped != null && equipped.startsWith(_prefix)
          ? equipped.substring(_prefix.length)
          : Cosmetics.defaultBackgroundId,
    );
  }

  void _sync() {
    if (!isClosed) emit(_fromSave(_ledger.save));
  }

  /// Buys and equips [item]. Returns false if it was not affordable.
  Future<bool> buy(BackgroundItem item) async {
    if (state.ownedBackgrounds.contains(item.id)) return true;
    return await _ledger.buyItem(
      '$_prefix${item.id}',
      price: item.price,
      equipSlot: _slot,
    );
  }

  Future<void> equip(BackgroundItem item) async {
    if (!state.ownedBackgrounds.contains(item.id)) return;
    await _ledger.equip(_slot, '$_prefix${item.id}');
  }

  @override
  Future<void> close() {
    _ledger.removeListener(_sync);
    return super.close();
  }
}
