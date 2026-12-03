import 'package:equatable/equatable.dart';
import 'package:tint_engine/src/model/bottle.dart';

/// Immutable snapshot of every bottle in a level.
class LevelState extends Equatable {
  LevelState(List<Bottle> bottles) : bottles = List.unmodifiable(bottles);

  /// Builds a state from plain layer lists (handy for tests and level files).
  factory LevelState.fromLayers(
    List<List<int>> layers, {
    int capacity = defaultBottleCapacity,
  }) {
    return LevelState([for (final l in layers) Bottle(l, capacity: capacity)]);
  }

  final List<Bottle> bottles;

  int get bottleCount => bottles.length;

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
