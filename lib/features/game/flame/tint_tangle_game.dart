import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flame_bloc/flame_bloc.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/flame/components/background_component.dart';
import 'package:tint_tangle/features/game/flame/components/board_component.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';

/// The Flame view of one level. Rules live in [LevelBloc].
class TintTangleGame extends FlameGame {
  TintTangleGame({
    required this.bloc,
    required this.audio,
    this.backgroundKey = 'backgrounds/bg_lab.png',
    this.settings,
    this.tutorialHand = false,
  });

  /// Flame image-cache key of the equipped background.
  final String backgroundKey;

  final LevelBloc bloc;
  final AudioService audio;

  /// Player settings, read every frame so Settings toggles (colour-blind
  /// symbols, reduce motion) apply live. Null means all off.
  final SettingsCubit? settings;

  /// Allows the pointing hand on the hand-made tutorial levels.
  final bool tutorialHand;

  /// Draw a symbol on every liquid layer.
  bool get colourBlind => settings?.state.colourBlind ?? false;

  /// Calmer decorative motion.
  bool get reduceMotion => settings?.state.reduceMotion ?? false;

  /// True on the hand-made tutorial levels when [tutorialHand] is on.
  bool get showsTutorialHand =>
      tutorialHand && TutorialLevels.layersFor(bloc.state.levelNumber) != null;

  @override
  Future<void> onLoad() async {
    await images.loadAll([
      backgroundKey,
      'bottles/bottle_back.png',
      'bottles/bottle_front.png',
      'bottles/pedestal.png',
    ]);
    await add(BackgroundComponent(image: images.fromCache(backgroundKey)));
    await add(
      FlameBlocProvider<LevelBloc, LevelPlayState>.value(
        value: bloc,
        children: [BoardComponent(audio: audio)],
      ),
    );
  }

  @override
  Color backgroundColor() => const Color(0xFF14062B);
}
