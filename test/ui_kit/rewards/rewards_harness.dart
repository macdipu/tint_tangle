import 'package:flutter/widgets.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_sounds.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_sounds_scope.dart';

/// Minimal app shell for reward widgets: text direction, media query (with
/// the reduce-motion flag), a root overlay for bursts and fake sounds.
Widget rewardsHarness({
  required Widget child,
  NoopAudioService? audio,
  bool reduced = false,
}) {
  final sounds = RewardSounds(
    audio: audio ?? NoopAudioService(),
    soundOn: () => true,
  );
  return MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 800),
      disableAnimations: reduced,
    ),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: RewardSoundsScope(
        sounds: sounds,
        child: Overlay.wrap(child: Center(child: child)),
      ),
    ),
  );
}
