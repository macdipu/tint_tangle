import 'dart:ui';

import 'package:tint_tangle/core/constants/palette.dart';
import 'package:tint_tangle/features/game/flame/look/jar_spec.dart';
import 'package:tint_tangle/features/game/flame/render/colour_symbols.dart';
import 'package:tint_tangle/features/game/flame/render/liquid_layer.dart';
import 'package:tint_tangle/features/game/flame/render/tilted_liquid.dart';

/// Draws a colour-blind symbol in every liquid layer band.
///
/// Uses the same frame as LiquidRenderer (bottle design space, counter-rotated
/// while tilting) so symbols ride on the liquid during a pour. Meant to be
/// drawn after the glass so the glass shine never hides them.
class SymbolRenderer {
  SymbolRenderer([this.jar = JarSpec.flask])
    : _cx = jar.columnCenterX,
      _columnMidY = jar.columnMidY,
      _glass = jar.glass,
      _tilt = TiltedLiquid(jar);

  final JarSpec jar;
  final double _cx;
  final double _columnMidY;

  /// Below this share of a layer a band is too thin for a readable symbol.
  static const minBand = 0.25;

  final Path _glass;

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
    bool coveredOnly = false,
  }) {
    lastDrawn = 0;
    if (layers.isEmpty) return;
    final tilted = counterRotation != 0;
    if (tilted) _tilt.tilt(counterRotation);
    canvas
      ..save()
      ..clipPath(_glass);
    if (tilted) {
      canvas
        ..translate(_cx, _columnMidY)
        ..rotate(counterRotation)
        ..translate(-_cx, -_columnMidY);
    }
    var units = 0.0;
    for (var i = 0; i < layers.length; i++) {
      final layer = layers[i];
      final amount = layer.amount;
      if (amount <= 0) continue;
      // Covered layers always get their question mark; colour symbols
      // only in colour-blind mode.
      final covered = layer.color == TintPalette.mystery;
      final id = ColourSymbols.idOf(layer.color);
      final path = covered
          ? ColourSymbols.question
          : coveredOnly || id == null
          ? null
          : ColourSymbols.forId(id);
      // Merged runs of one colour get one symbol per whole layer.
      final bands = amount < 1.5 ? 1 : amount.round();
      final bandUnits = amount / bands;
      if (path != null && bandUnits >= minBand) {
        final s = bandUnits >= 0.7 ? 1.0 : bandUnits / 0.7;
        for (var b = 0; b < bands; b++) {
          // Middle of the band, measured in liquid units from the bottom.
          final mid = units + (b + 0.5) * bandUnits;
          var x = _cx;
          var y = jar.liquidBottom - mid * jar.layerHeight;
          if (tilted) {
            // Ride on the tilted liquid: same level rule, centred across
            // the glass at that level.
            y = _tilt.levelFor(mid);
            if (_tilt.spanAt(y, _span)) x = (_span[0] + _span[1]) / 2;
          }
          canvas
            ..save()
            ..translate(x, y)
            ..scale(s)
            ..drawPath(path, _outline)
            ..drawPath(path, _fill)
            ..restore();
          lastDrawn++;
        }
      }
      units += amount;
    }
    canvas.restore();
  }

  final TiltedLiquid _tilt;
  final List<double> _span = [0, 0];
}
