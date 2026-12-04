import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/services/haptics/haptics_service.dart';

/// The sound + vibration answer every kit widget gives to a touch, so no tap
/// is silent (§14.2 rule 3) and each widget does not re-check the settings.
class GameFeedback {
  GameFeedback({
    required this._audio,
    required this._haptics,
    required this._soundOn,
    required this._vibrationOn,
  });

  /// Reads the toggles at tap time, so a change in Settings applies at once
  /// without rebuilding the widgets that hold this object.
  factory GameFeedback.fromSettings(
    SettingsCubit settings, {
    required AudioService audio,
    required HapticsService haptics,
  }) => GameFeedback(
    audio: audio,
    haptics: haptics,
    soundOn: () => settings.state.soundOn,
    vibrationOn: () => settings.state.vibrationOn,
  );

  final AudioService _audio;
  final HapticsService _haptics;
  final bool Function() _soundOn;
  final bool Function() _vibrationOn;

  /// Button press: click sound plus a light haptic tick.
  void tap() {
    if (_soundOn()) _audio.play(Sfx.button);
    if (_vibrationOn()) _haptics.light();
  }
}
