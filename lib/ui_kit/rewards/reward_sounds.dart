import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_kind.dart';

/// Coin and star sounds for counters and bursts, gated by the sound toggle
/// the same way GameFeedback gates the button click.
class RewardSounds {
  RewardSounds({required this._audio, required this._soundOn});

  /// Reads the toggle at play time, so muting mid-burst applies at once.
  factory RewardSounds.fromSettings(
    SettingsCubit settings, {
    required AudioService audio,
  }) => RewardSounds(audio: audio, soundOn: () => settings.state.soundOn);

  final AudioService _audio;
  final bool Function() _soundOn;

  void play(RewardKind kind) {
    if (_soundOn()) _audio.play(kind.sfx);
  }
}
