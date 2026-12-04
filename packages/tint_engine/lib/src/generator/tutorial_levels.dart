import 'package:tint_engine/src/model/level_state.dart';

/// Hand-made first levels (LEVEL_PLAN onboarding): level 1 is one obvious
/// pour, level 2 has exactly one legal first move and wins in two. Level 3,
/// the first generated one, introduces the empty bottle.
abstract final class TutorialLevels {
  static const _boards = <int, List<List<int>>>{
    1: [
      [0, 0, 0],
      [0],
    ],
    2: [
      [0, 0, 0, 1],
      [1, 1, 1],
      [0],
    ],
  };

  /// Last hand-made level.
  static const count = 2;

  /// Bottle layers (bottom to top) for [level], or null when generated.
  static List<List<int>>? layersFor(int level) => _boards[level];

  /// Board for [level], or null when the level is generated.
  static LevelState? board(int level) {
    final layers = _boards[level];
    return layers == null ? null : LevelState.fromLayers(layers);
  }
}
