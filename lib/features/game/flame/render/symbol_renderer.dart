import 'dart:ui';

import 'package:tint_tangle/features/game/flame/render/bottle_geometry.dart';
import 'package:tint_tangle/features/game/flame/render/colour_symbols.dart';
import 'package:tint_tangle/features/game/flame/render/liquid_layer.dart';

typedef _G = BottleGeometry;

/// Draws a colour-blind symbol in every liquid layer band.
///
/// Uses the same frame as LiquidRenderer (bottle design space, counter-rotated
/// while tilting) so symbols ride on the liquid during a pour. Meant to be
/// drawn after the glass so the glass shine never hides them.
class SymbolRenderer {
  static const double _cx = (_G.liquidLeft + _G.liquidRight) / 2;
  static const double _columnMidY = (_G.liquidTop + _G.liquidBottom) / 2;

  /// Below this share of a layer a band is too thin for a readable symbol.
  static const minBand = 0.25;

  static final Path _glass = BottleGeometry.glassPath();

  final Paint _outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 6
    ..strokeJoin = StrokeJoin.round
    ..color = const Color(0xD91A0B2E);
  final Paint _fill = Paint()..color = const Color(0xFFFFFFFF);

  /// Symbols drawn by the last [paint] call (for tests).
  int lastDrawn = 0;

  void paint(
    Canvas canvas,
    List<LiquidLayer> layers, {
    double counterRotation = 0,
  }) {
    lastDrawn = 0;
    if (layers.isEmpty) return;
    canvas
      ..save()
      ..clipPath(_glass);
    if (counterRotation != 0) {
      canvas
        ..translate(_cx, _columnMidY)
        ..rotate(counterRotation)
        ..translate(-_cx, -_columnMidY);
    }
    var yBottom = _G.liquidBottom;
    for (var i = 0; i < layers.length; i++) {
      final layer = layers[i];
      final amount = layer.amount;
      if (amount <= 0) continue;
      final height = amount * _G.layerHeight;
      final id = ColourSymbols.idOf(layer.color);
      // Merged runs of one colour get one symbol per whole layer.
      final bands = amount < 1.5 ? 1 : amount.round();
      final bandUnits = amount / bands;
      if (id != null && bandUnits >= minBand) {
        final s = bandUnits >= 0.7 ? 1.0 : bandUnits / 0.7;
        final path = ColourSymbols.forId(id);
        final bandH = height / bands;
        for (var b = 0; b < bands; b++) {
          canvas
            ..save()
            ..translate(_cx, yBottom - (b + 0.5) * bandH)
            ..scale(s)
            ..drawPath(path, _outline)
            ..drawPath(path, _fill)
            ..restore();
          lastDrawn++;
        }
      }
      yBottom -= height;
    }
    canvas.restore();
  }
}
