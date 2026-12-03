import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/features/economy/helper_wallet.dart';

/// Coin balance. State is just the number of coins.
class EconomyCubit extends Cubit<int> implements HelperWallet {
  EconomyCubit(this._repo) : super(0);

  final EconomyRepository _repo;

  Future<void> load() async => emit(await _repo.loadCoins());

  Future<void> earn(int amount) async {
    if (amount <= 0) return;
    emit(state + amount);
    await _repo.saveCoins(state);
  }

  @override
  Future<void> refund(int amount) => earn(amount);

  /// Spends [price] if the balance allows. Returns whether it did.
  @override
  Future<bool> trySpend(int price) async {
    if (price > state) return false;
    emit(state - price);
    await _repo.saveCoins(state);
    return true;
  }
}
