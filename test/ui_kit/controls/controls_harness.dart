import 'package:flutter/widgets.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/services/haptics/haptics_service.dart';
import 'package:tint_tangle/ui_kit/feedback/game_feedback.dart';
import 'package:tint_tangle/ui_kit/feedback/game_feedback_scope.dart';

/// Fake sound + haptics behind a [GameFeedbackScope], so tests can count
/// how often a control answered a touch.
class ControlsHarness {
  final audio = NoopAudioService();
  final haptics = FakeHapticsService();

  int get feedbackCount => haptics.lightCount;

  Widget wrap(Widget child, {bool reduceMotion = false}) => MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: GameFeedbackScope(
        feedback: GameFeedback(
          audio: audio,
          haptics: haptics,
          soundOn: () => true,
          vibrationOn: () => true,
        ),
        child: Center(child: child),
      ),
    ),
  );
}
