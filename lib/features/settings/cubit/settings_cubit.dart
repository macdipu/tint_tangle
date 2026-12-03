import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';

/// Sound on/off. State is the current "sound on" flag.
class SettingsCubit extends Cubit<bool> {
  SettingsCubit(this._repo) : super(_repo.soundOn);

  final SettingsRepository _repo;

  Future<void> setSound({required bool on}) async {
    emit(on);
    await _repo.saveSoundOn(value: on);
  }
}
