import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';
import 'package:tint_tangle/features/settings/cubit/settings_state.dart';

export 'settings_state.dart';

/// Sound, vibration and reduce motion, saved as soon as they change.
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(this._repo)
    : super(
        SettingsState(
          soundOn: _repo.soundOn,
          vibrationOn: _repo.vibrationOn,
          reduceMotion: _repo.reduceMotion,
        ),
      );

  final SettingsRepository _repo;

  Future<void> setSound({required bool on}) async {
    emit(state.copyWith(soundOn: on));
    await _repo.saveSoundOn(value: on);
  }

  Future<void> setVibration({required bool on}) async {
    emit(state.copyWith(vibrationOn: on));
    await _repo.saveVibrationOn(value: on);
  }

  Future<void> setReduceMotion({required bool on}) async {
    emit(state.copyWith(reduceMotion: on));
    await _repo.saveReduceMotion(value: on);
  }
}
