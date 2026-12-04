import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/services/haptics/haptics_service.dart';
import 'package:tint_tangle/ui_kit/feedback/game_feedback.dart';
import 'package:tint_tangle/ui_kit/feedback/game_feedback_scope.dart';

/// Wraps kit surfaces in an app with recorded (fake) sound and haptics.
class SurfacesHarness {
  final audio = NoopAudioService();
  final haptics = FakeHapticsService();

  late final feedback = GameFeedback(
    audio: audio,
    haptics: haptics,
    soundOn: () => true,
    vibrationOn: () => true,
  );

  /// Number of tap answers (sound + haptic) given so far.
  int get taps {
    assert(audio.played.length == haptics.lightCount, 'sfx without haptic');
    return haptics.lightCount;
  }

  Widget app(Widget home) => GameFeedbackScope(
    feedback: feedback,
    child: MaterialApp(debugShowCheckedModeBanner: false, home: home),
  );
}
