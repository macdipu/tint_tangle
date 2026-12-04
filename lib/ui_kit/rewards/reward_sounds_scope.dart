import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_sounds.dart';

/// Hands [RewardSounds] to reward widgets below it, mirroring
/// GameFeedbackScope: tests put fakes here, the app may use the fallback.
class RewardSoundsScope extends InheritedWidget {
  const RewardSoundsScope({
    required this.sounds,
    required super.child,
    super.key,
  });

  final RewardSounds sounds;

  // flame_audio caches clips globally; this wrapper only forwards to that
  // cache, so sharing one keeps bursts from creating players per coin.
  static final AudioService _fallbackAudio = FlameAudioService();

  /// The nearest scope's sounds, else real audio gated by [SettingsCubit].
  static RewardSounds of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<RewardSoundsScope>();
    if (scope != null) return scope.sounds;
    return RewardSounds.fromSettings(
      context.read<SettingsCubit>(),
      audio: _fallbackAudio,
    );
  }

  @override
  bool updateShouldNotify(RewardSoundsScope oldWidget) =>
      sounds != oldWidget.sounds;
}
