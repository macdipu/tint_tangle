import 'dart:ui';

/// A run of one liquid color. [amount] is in layer units (1 = one layer),
/// fractional while a pour animates.
class LiquidLayer {
  LiquidLayer(this.color, this.amount);

  /// Merges neighbouring layers of the same color into single runs.
  static List<LiquidLayer> fromColors(List<Color> bottomToTop) {
    final layers = <LiquidLayer>[];
    for (final c in bottomToTop) {
      if (layers.isNotEmpty && layers.last.color == c) {
        layers.last.amount += 1;
      } else {
        layers.add(LiquidLayer(c, 1));
      }
    }
    return layers;
  }

  final Color color;
  double amount;

  LiquidLayer copy() => LiquidLayer(color, amount);

  @override
  String toString() => 'LiquidLayer($color x${amount.toStringAsFixed(2)})';
}
