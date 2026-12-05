import 'package:tint_engine/src/generator/level_params.dart';
import 'package:tint_engine/src/model/bottle.dart';
import 'package:tint_engine/src/model/level_state.dart';

/// The small-bottle mechanic (LEVEL_PLAN section 3): from level 151 some
/// levels shrink one empty bottle by a layer, so there is less room to
/// move. The level tool picks the levels and proves they still solve.
abstract final class SmallBottles {
  /// First level with a small bottle (a breather, so it is met gently).
  static const firstLevel = 151;

  /// Layers a small bottle holds.
  static const int capacity = defaultBottleCapacity - 1;

  /// Whether [level] gets a small bottle: [firstLevel], then normal-slot
  /// levels. Locks go on the harder slots, so the two never stack.
  static bool wanted(int level) {
    if (level < firstLevel) return false;
    return level == firstLevel || LevelCurve.slotFor(level) == LevelSlot.normal;
  }

  /// Empty bottles that could shrink, last first (the board's far end).
  static List<int> candidates(LevelState state) => [
    for (var i = state.bottleCount - 1; i >= 0; i--)
      if (state.bottles[i].isEmpty &&
          state.bottles[i].capacity == defaultBottleCapacity &&
          state.bottles[i].lock == null)
        i,
  ];

  /// [state] with bottle [index] shrunk to [capacity].
  static LevelState apply(LevelState state, int index) {
    final b = state.bottles[index];
    return state.replace(index, Bottle(b.layers, capacity: capacity));
  }
}
