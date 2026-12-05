import 'package:tint_engine/src/generator/level_params.dart';
import 'package:tint_engine/src/generator/seeded_rng.dart';
import 'package:tint_engine/src/model/level_state.dart';

/// The hidden-layers mechanic (LEVEL_PLAN section 3): from level 41 some
/// lower layers start covered and show their color once they reach the top.
///
/// Covering is decided from the level number alone, so the bundled level
/// pack stays as it is and every device covers the same layers.
abstract final class HiddenLayers {
  /// First level with covered layers; it covers only [introCount].
  static const firstLevel = 41;

  /// Layers covered on [firstLevel], so the idea is met gently.
  static const introCount = 2;

  /// Most covered layers in one bottle, so every bottle still shows a few.
  static const maxPerBottle = 2;

  /// Share of the filled layers covered on [level] (0 before [firstLevel]).
  static double shareFor(int level) {
    if (level < firstLevel) return 0;
    final base = level <= 60
        ? 0.15
        : level <= 100
        ? 0.22
        : level <= 150
        ? 0.3
        : 0.4;
    // Breathers stay light, like their color count.
    return LevelCurve.slotFor(level) == LevelSlot.breather ? base / 2 : base;
  }

  /// How many layers [level] covers on [state].
  static int countFor(int level, LevelState state) {
    if (level < firstLevel) return 0;
    if (level == firstLevel) return introCount;
    final filled = state.bottles.fold<int>(0, (s, b) => s + b.length);
    return (filled * shareFor(level)).round();
  }

  /// [state] with [level]'s layers covered. Layers are spread one at a time
  /// over random bottles, never the top layer and at most [maxPerBottle]
  /// per bottle. [attempt] picks another spread of the same count: the level
  /// tool stores one when the first spread would force a guess
  /// (ForcedGuessCheck); 0 keeps the original spread. [count] replaces
  /// [countFor] for boards where no spread of the full count is fair.
  static LevelState apply(
    LevelState state,
    int level, {
    int attempt = 0,
    int? count,
  }) {
    var left = count ?? countFor(level, state);
    if (left == 0) return state;
    final counts = List<int>.filled(state.bottleCount, 0);
    final rng = SeededRng(level * 7919 + 17 + attempt * 104729);
    while (left > 0) {
      final open = [
        for (var i = 0; i < state.bottleCount; i++)
          if (counts[i] < maxPerBottle &&
              counts[i] < state.bottles[i].length - 1)
            i,
      ];
      if (open.isEmpty) break;
      counts[open[rng.nextInt(open.length)]]++;
      left--;
    }
    return LevelState([
      for (var i = 0; i < state.bottleCount; i++)
        state.bottles[i].withHidden(counts[i]),
    ]);
  }
}
