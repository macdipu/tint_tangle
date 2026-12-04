import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/services/haptics/haptics_service.dart';
import 'package:tint_tangle/ui_kit/feedback/game_feedback.dart';

/// Hands a [GameFeedback] to kit widgets below it. Tests wrap widgets in a
/// scope with fake services; the app may rely on the fallback in [of].
class GameFeedbackScope extends InheritedWidget {
  const GameFeedbackScope({
    required this.feedback,
    required super.child,
    super.key,
  });

  final GameFeedback feedback;

  // One shared player for the fallback: flame_audio caches clips globally,
  // so a new service per tap would only add garbage.
  static final AudioService _fallbackAudio = FlameAudioService();

  /// The nearest scope's feedback, else real audio and haptics gated by the
  /// app's [SettingsCubit]. The fallback keeps kit widgets working before a
  /// scope is wired at the app root.
  static GameFeedback of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<GameFeedbackScope>();
    if (scope != null) return scope.feedback;
    return GameFeedback.fromSettings(
      context.read<SettingsCubit>(),
      audio: _fallbackAudio,
      haptics: const SystemHapticsService(),
    );
  }

  @override
  bool updateShouldNotify(GameFeedbackScope oldWidget) =>
      feedback != oldWidget.feedback;
}
