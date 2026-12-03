import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flame_bloc/flame_bloc.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/flame/components/background_component.dart';
import 'package:tint_tangle/features/game/flame/components/board_component.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';

/// The Flame view of one level. Rules live in [LevelBloc].
class TintTangleGame extends FlameGame {
  TintTangleGame({
    required this.bloc,
    required this.audio,
    this.backgroundKey = 'backgrounds/bg_lab.png',
  });

  /// Flame image-cache key of the equipped background.
  final String backgroundKey;

  final LevelBloc bloc;
  final AudioService audio;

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
