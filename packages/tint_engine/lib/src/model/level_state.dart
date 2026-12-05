import 'package:equatable/equatable.dart';
import 'package:tint_engine/src/model/bottle.dart';

/// Immutable snapshot of every bottle in a level.
class LevelState extends Equatable {
  LevelState(List<Bottle> bottles) : bottles = List.unmodifiable(bottles);

  /// Builds a state from plain layer lists (handy for tests and level files).
  /// [locks] maps a bottle index to its key color, [capacities] a bottle
  /// index to its own size (small bottles).
  factory LevelState.fromLayers(
    List<List<int>> layers, {
    int capacity = defaultBottleCapacity,
    Map<int, int> locks = const {},
    Map<int, int> capacities = const {},
  }) {
    return LevelState([
      for (var i = 0; i < layers.length; i++)
        Bottle(layers[i], capacity: capacities[i] ?? capacity, lock: locks[i]),
    ]);
  }

  final List<Bottle> bottles;

  int get bottleCount => bottles.length;

  /// Whether bottle [index] is still locked: it has a key color and no
  /// bottle is full of that color yet. Worked out from the board, so an
  /// undo that breaks the key bottle locks it again.
  bool isLocked(int index) {
    final key = bottles[index].lock;
    if (key == null) return false;
    for (final b in bottles) {
      if (b.isComplete && b.topColor == key) return false;
    }
    return true;
  }

  /// True when any bottle starts with a lock.
  bool get hasLocks => bottles.any((b) => b.lock != null);

  /// Won when every bottle is empty or full with a single color.
  bool get isWon => bottles.every((b) => b.isSolved);

  /// A copy with bottle [index] replaced.
  LevelState replace(int index, Bottle bottle) {
    final next = [...bottles];
    next[index] = bottle;
    return LevelState(next);
  }

  /// A copy with the two bottles replaced (used by pours).
  LevelState replaceTwo(int a, Bottle bottleA, int b, Bottle bottleB) {
    final next = [...bottles];
    next[a] = bottleA;
    next[b] = bottleB;
    return LevelState(next);
  }

  /// The "extra bottle" helper: one more empty bottle.
  LevelState withExtraBottle({int capacity = defaultBottleCapacity}) {
    return LevelState([...bottles, Bottle(const [], capacity: capacity)]);
  }

  /// Key that ignores bottle order, so permutations of the same position
  /// count as one state in the solver.
  String get canonicalKey {
    final parts = [
      for (final b in bottles)
        String.fromCharCodes([
          48 + b.capacity,
          // A locked bottle differs from an open one with the same layers.
          if (b.lock != null) ...[76, 48 + b.lock!],
          for (final c in b.layers) 48 + c,
        ]),
    ]..sort();
    return parts.join('|');
  }

  @override
  List<Object?> get props => [bottles];

  @override
  String toString() => 'LevelState($bottles)';
}
