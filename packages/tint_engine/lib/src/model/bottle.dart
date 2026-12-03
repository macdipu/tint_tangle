import 'package:equatable/equatable.dart';

/// Default number of layers a bottle can hold.
const defaultBottleCapacity = 4;

/// An immutable bottle: color ids stacked bottom to top.
class Bottle extends Equatable {
  Bottle(List<int> layers, {this.capacity = defaultBottleCapacity})
    : layers = List.unmodifiable(layers),
      assert(layers.length <= capacity, 'More layers than capacity');

  /// Color ids, index 0 is the bottom layer.
  final List<int> layers;
  final int capacity;

  int get length => layers.length;
  int get freeSpace => capacity - layers.length;
  bool get isEmpty => layers.isEmpty;
  bool get isFull => layers.length == capacity;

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

  /// A copy without the top [count] layers.
  Bottle removeTop(int count) {
    assert(count >= 0 && count <= layers.length, 'Cannot remove $count');
    return Bottle(layers.sublist(0, layers.length - count), capacity: capacity);
  }

  /// A copy with [count] layers of [color] added on top.
  Bottle addTop(int color, int count) {
    assert(count >= 0 && count <= freeSpace, 'Not enough space for $count');
    return Bottle([
      ...layers,
      ...List.filled(count, color),
    ], capacity: capacity);
  }

  @override
  List<Object?> get props => [layers, capacity];

  @override
  String toString() => 'Bottle($layers/$capacity)';
}
