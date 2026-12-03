import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/data/repositories/cosmetics_repository.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/shop/cosmetics.dart';

/// What the player owns and has equipped. Buying goes through
/// [EconomyCubit] so coins can never go negative.
class CosmeticsCubit extends Cubit<CosmeticsSave> {
  CosmeticsCubit(this._repo, this._economy) : super(const CosmeticsSave());

  final CosmeticsRepository _repo;
  final EconomyCubit _economy;

  Future<void> load() async => emit(await _repo.load());

  /// Buys and equips [item]. Returns false if it was not affordable.
  Future<bool> buy(BackgroundItem item) async {
    if (state.ownedBackgrounds.contains(item.id)) return true;
    if (!await _economy.trySpend(item.price)) return false;
    await _commit(
      CosmeticsSave(
        ownedBackgrounds: {...state.ownedBackgrounds, item.id},
        background: item.id,
      ),
    );
    return true;
  }

  Future<void> equip(BackgroundItem item) async {
    if (!state.ownedBackgrounds.contains(item.id)) return;
    await _commit(
      CosmeticsSave(
        ownedBackgrounds: state.ownedBackgrounds,
        background: item.id,
      ),
    );
  }

  Future<void> _commit(CosmeticsSave next) async {
    emit(next);
    await _repo.save(next);
  }
}
