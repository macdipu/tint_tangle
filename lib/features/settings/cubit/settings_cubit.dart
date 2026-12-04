import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';
import 'package:tint_tangle/features/settings/cubit/settings_state.dart';

export 'settings_state.dart';

/// Player settings (sound, music, vibration, reduce motion, colour-blind
/// symbols), saved as soon as they change.
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(this._repo)
    : super(
        SettingsState(
          soundOn: _repo.soundOn,
          vibrationOn: _repo.vibrationOn,
          reduceMotion: _repo.reduceMotion,
          musicOn: _repo.musicOn,
          colourBlind: _repo.colourBlind,
          remindersOn: _repo.remindersOn,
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

  Future<void> setMusic({required bool on}) async {
    emit(state.copyWith(musicOn: on));
    await _repo.saveMusicOn(value: on);
  }

  Future<void> setColourBlind({required bool on}) async {
    emit(state.copyWith(colourBlind: on));
    await _repo.saveColourBlind(value: on);
  }

  /// Saves the choice only; the caller asks for the system permission first.
  Future<void> setReminders({required bool on}) async {
    emit(state.copyWith(remindersOn: on));
    await _repo.saveRemindersOn(value: on);
  }
}
