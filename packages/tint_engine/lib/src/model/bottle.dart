import 'dart:math' as math;

import 'package:equatable/equatable.dart';

/// Default number of layers a bottle can hold.
const defaultBottleCapacity = 4;

/// An immutable bottle: color ids stacked bottom to top.
class Bottle extends Equatable {
  /// [hidden] bottom layers start covered (the hidden-layers mechanic). The
  /// top layer is always shown, so the count is clamped below [layers]'
  /// length.
  Bottle(
    List<int> layers, {
    this.capacity = defaultBottleCapacity,
    int hidden = 0,
    this.lock,
  }) : layers = List.unmodifiable(layers),
       hidden = math.max(0, math.min(hidden, layers.length - 1)),
       assert(layers.length <= capacity, 'More layers than capacity');

  /// Color ids, index 0 is the bottom layer.
  final List<int> layers;
  final int capacity;

  /// Bottom layers still covered. Only what the player sees: pours, the
  /// solver and winning all use the real colors, so a level's par holds.
  final int hidden;

  /// Key color of a locked bottle (the locked-bottle mechanic), or null.
  /// It cannot be poured from or into until another bottle is full of the
  /// key color; see `LevelState.isLocked`.
  final int? lock;

  int get length => layers.length;
  int get freeSpace => capacity - layers.length;
  bool get isEmpty => layers.isEmpty;
  bool get isFull => layers.length == capacity;

  /// Whether layer [index] (0 = bottom) is covered.
  bool isHidden(int index) => index < hidden;

  /// Color on top, or null when empty.
  int? get topColor => layers.isEmpty ? null : layers.last;

  /// How many contiguous layers of [topColor] sit on top.
  int get topRunLength {
    if (layers.isEmpty) return 0;
    final top = layers.last;
    var run = 0;
    for (var i = layers.length - 1; i >= 0 && layers[i] == top; i--) {
      run++;
    }
    return run;
  }

  /// True when it holds layers and they are all one color.
  bool get isUniform => layers.isNotEmpty && topRunLength == layers.length;

  /// Solved bottle: empty, or full of a single color.
  bool get isSolved => isEmpty || (isFull && isUniform);

  /// Holds a whole color: full, one color, and normal size. A small bottle
  /// full of one color is not complete, because each color has
  /// [defaultBottleCapacity] layers and the rest are elsewhere.
  bool get isComplete =>
      isFull && isUniform && capacity >= defaultBottleCapacity;

  /// A copy without the top [count] layers. A covered layer that ends up on
  /// top is revealed, and stays revealed.
  Bottle removeTop(int count) {
    assert(count >= 0 && count <= layers.length, 'Cannot remove $count');
    return Bottle(
      layers.sublist(0, layers.length - count),
      capacity: capacity,
      hidden: hidden,
      lock: lock,
    );
  }

  /// A copy with [count] layers of [color] added on top. A finished bottle
  /// shows everything: its colors are no longer a secret.
  Bottle addTop(int color, int count) {
    assert(count >= 0 && count <= freeSpace, 'Not enough space for $count');
    final next = [...layers, ...List.filled(count, color)];
    final done = next.length == capacity && next.every((c) => c == color);
    return Bottle(
      next,
      capacity: capacity,
      hidden: done ? 0 : hidden,
      lock: lock,
    );
  }

  /// A copy with [count] bottom layers covered.
  Bottle withHidden(int count) =>
      Bottle(layers, capacity: capacity, hidden: count, lock: lock);

  /// A copy locked until a bottle is full of [color] (null unlocks).
  Bottle withLock(int? color) =>
      Bottle(layers, capacity: capacity, hidden: hidden, lock: color);

  @override
  List<Object?> get props => [layers, capacity, hidden, lock];

  @override
  String toString() => hidden == 0
      ? 'Bottle($layers/$capacity)'
      : 'Bottle($layers/$capacity, $hidden hidden)';
}
