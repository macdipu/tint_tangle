import 'package:tint_engine/src/generator/level_params.dart';
import 'package:tint_engine/src/generator/seeded_rng.dart';
import 'package:tint_engine/src/model/level_state.dart';

/// The locked-bottle mechanic (LEVEL_PLAN section 3): from level 101 some
/// levels lock one filled bottle until another bottle is full of its key
/// color. The level tool picks the lock and proves the level still solves.
abstract final class LockedBottles {
  /// First level that can have a lock.
  static const firstLevel = 101;

  /// Whether [level] gets a lock: every medium-or-harder level from
  /// [firstLevel], so breathers and normal levels stay open.
  static bool wanted(int level) {
    if (level < firstLevel) return false;
    if (level == firstLevel) return true;
    return switch (LevelCurve.slotFor(level)) {
      LevelSlot.medium ||
      LevelSlot.hard ||
      LevelSlot.mediumHard ||
      LevelSlot.boss => true,
      LevelSlot.breather || LevelSlot.normal => false,
    };
  }

  /// Every allowed (bottle, key color) pair on [state], in a seeded order.
  ///
  /// The locked bottle holds layers, so locking it costs no empty bottle,
  /// and holds none of the key color, so the key can be finished while it
  /// waits. A key already finished on the board would open it at once.
  static List<({int bottle, int key})> candidates(LevelState state, int seed) {
    final colors = <int>{for (final b in state.bottles) ...b.layers};
    final done = {
      for (final b in state.bottles)
        if (b.isFull && b.isUniform) b.topColor!,
    };
    final result = <({int bottle, int key})>[
      for (var i = 0; i < state.bottleCount; i++)
        if (!state.bottles[i].isEmpty && !state.bottles[i].isSolved)
          for (final k in colors.toList()..sort())
            if (!done.contains(k) && !state.bottles[i].layers.contains(k))
              (bottle: i, key: k),
    ];
    SeededRng(seed).shuffle(result);
    return result;
  }

  /// [state] with bottle [bottle] locked on [key].
  static LevelState apply(LevelState state, int bottle, int key) =>
      state.replace(bottle, state.bottles[bottle].withLock(key));
}
