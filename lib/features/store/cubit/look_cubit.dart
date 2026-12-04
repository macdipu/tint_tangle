import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/game/flame/look/look.dart';

export 'package:tint_tangle/features/game/flame/look/look.dart';

/// The player's equipped [Look], kept in step with the [Ledger]. The menu
/// backdrop and the game read this; nothing else resolves equipped ids.
class LookCubit extends Cubit<Look> {
  LookCubit(this._ledger, {this.resolver = const LookResolver()})
    : super(resolver.resolve(_ledger.save.equipped)) {
    _ledger.addListener(_sync);
  }

  final Ledger _ledger;
  final LookResolver resolver;

  void _sync() {
    if (!isClosed) emit(resolver.resolve(_ledger.save.equipped));
  }

  @override
  Future<void> close() {
    _ledger.removeListener(_sync);
    return super.close();
  }
}
