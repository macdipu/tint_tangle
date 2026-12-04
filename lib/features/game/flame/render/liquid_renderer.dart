import 'dart:math' as math;
import 'dart:ui';

import 'package:tint_tangle/features/game/flame/render/bottle_geometry.dart';
import 'package:tint_tangle/features/game/flame/render/liquid_layer.dart';
import 'package:tint_tangle/features/game/flame/render/tilted_liquid.dart';

typedef _G = BottleGeometry;

/// Draws liquid inside a bottle with a 3D cylinder look.
///
/// Paints and shaders are built once per color and reused, so drawing a frame
/// allocates no paints. Used by the game and by the offline asset tool.
class LiquidRenderer {
  static const double _cx = (_G.liquidLeft + _G.liquidRight) / 2;
  static const double _rx = (_G.liquidRight - _G.liquidLeft) / 2;
  static const double _columnMidY = (_G.liquidTop + _G.liquidBottom) / 2;

  static final Path _glass = BottleGeometry.glassPath();

  final Map<Color, _ColorPaints> _byColor = {};

  final Paint _depth = Paint()
    ..shader = Gradient.linear(
      const Offset(0, _G.liquidTop),
      const Offset(0, _G.liquidBottom + _G.surfaceRadiusY),
      const [Color(0x1AFFFFFF), Color(0x00000000), Color(0x2E000000)],
      const [0, 0.5, 1],
    );

  final Paint _seam = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..color = const Color(0x2EFFFFFF);

  final Paint _surfaceEdge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..color = const Color(0x73FFFFFF);

  /// Draws [layers] (bottom to top) in the bottle's design space.
  ///
  /// [counterRotation] (radians) keeps the surface level while the bottle
  /// tilts: pass the negative of the bottle's angle. Tilted liquid keeps its
  /// volume, so it runs toward the neck ([TiltedLiquid]).
  void paint(
    Canvas canvas,
    List<LiquidLayer> layers, {
    double counterRotation = 0,
  }) {
    if (layers.isEmpty) return;
    if (counterRotation != 0) {
      _paintTilted(canvas, layers, counterRotation);
      return;
    }
    canvas
      ..save()
      ..clipPath(_glass);

    var yBottom = _G.liquidBottom;
    var drawn = 0;
    for (var i = 0; i < layers.length; i++) {
      final layer = layers[i];
      final height = layer.amount * _G.layerHeight;
      if (height <= 0.01) continue;
      final yTop = yBottom - height;
      final paints = _paintsFor(layer.color);

      final body = Rect.fromLTRB(_G.liquidLeft, yTop, _G.liquidRight, yBottom);
      final lowerEllipse = Rect.fromCenter(
        center: Offset(_cx, yBottom),
        width: _rx * 2,
        height: _G.surfaceRadiusY * 2,
      );

      canvas
        ..drawRect(body, paints.body)
        ..drawOval(lowerEllipse, paints.body)
        ..drawRect(body, _depth)
        ..drawOval(lowerEllipse, _depth);

      if (drawn > 0) {
        // Light seam where this layer's lower edge meets the one below.
        canvas.drawArc(lowerEllipse, 0, math.pi, false, _seam);
      }
      drawn++;
      yBottom = yTop;
    }

    if (drawn > 0) {
      // yBottom is now the surface of the top layer.
      final surface = Rect.fromCenter(
        center: const Offset(_cx, 0),
        width: _rx * 2,
        height: _G.surfaceRadiusY * 2,
      );
      final topColor = layers
          .lastWhere((l) => l.amount * _G.layerHeight > 0.01)
          .color;
      canvas
        ..save()
        ..translate(0, yBottom)
        ..drawOval(surface, _paintsFor(topColor).surface)
        ..drawOval(surface, _surfaceEdge)
        ..restore();
    }
    canvas.restore();
  }

  static final Rect _bottleBounds = Offset.zero & _G.designSize;
  final TiltedLiquid _tilt = TiltedLiquid();
  final List<double> _span = [0, 0];

  void _paintTilted(
    Canvas canvas,
    List<LiquidLayer> layers,
    double counterRotation,
  ) {
    final tilt = _tilt..tilt(counterRotation);
    canvas
      ..save()
      ..clipPath(_glass)
      ..clipPath(TiltedLiquid.insidePath)
      ..translate(_cx, _columnMidY)
      ..rotate(counterRotation)
      ..translate(-_cx, -_columnMidY);

    // Wide enough for any tilt; the clips trim it to the glass.
    const left = -400.0;
    const right = 656.0;
    var units = 0.0;
    var yBottom = tilt.bottomY + 4;
    var drawn = 0;
    Color? topColor;
    for (var i = 0; i < layers.length; i++) {
      final layer = layers[i];
      if (layer.amount * _G.layerHeight <= 0.01) continue;
      units += layer.amount;
      final yTop = tilt.levelFor(units);
      final paints = _paintsFor(layer.color);
      // Cut the band in the level frame, but shade it in the bottle's own
      // frame: the cylinder highlight belongs to the glass, not to gravity.
      canvas
        ..save()
        ..clipRect(Rect.fromLTRB(left, yTop, right, yBottom))
        ..translate(_cx, _columnMidY)
        ..rotate(-counterRotation)
        ..translate(-_cx, -_columnMidY)
        ..drawRect(_bottleBounds, paints.body)
        ..drawRect(_bottleBounds, _depth)
        ..restore();
      if (drawn > 0) {
        canvas.drawLine(Offset(left, yBottom), Offset(right, yBottom), _seam);
      }
      drawn++;
      topColor = layer.color;
      yBottom = yTop;
    }

    if (topColor != null && tilt.spanAt(yBottom, _span)) {
      // The surface stays a flat ellipse as wide as the glass at that level.
      final surface = Rect.fromLTRB(
        _span[0],
        yBottom - _G.surfaceRadiusY,
        _span[1],
        yBottom + _G.surfaceRadiusY,
      );
      canvas
        ..drawOval(surface, _paintsFor(topColor).surface)
        ..drawOval(surface, _surfaceEdge);
    }
    canvas.restore();
  }

  _ColorPaints _paintsFor(Color c) =>
      _byColor.putIfAbsent(c, () => _ColorPaints(c));
}

class _ColorPaints {
  _ColorPaints(Color c)
    : body = Paint()
        ..shader = Gradient.linear(
          const Offset(_G.liquidLeft, 0),
          const Offset(_G.liquidRight, 0),
          [
            _mix(c, 0xFF000000, 0.38),
            c,
            _mix(c, 0xFFFFFFFF, 0.22),
            c,
            _mix(c, 0xFF000000, 0.42),
          ],
          const [0, 0.16, 0.45, 0.8, 1],
        ),
      surface = Paint()
        ..shader = Gradient.radial(
          const Offset(LiquidRenderer._cx - 30, -2),
          LiquidRenderer._rx,
          [_mix(c, 0xFFFFFFFF, 0.55), _mix(c, 0xFFFFFFFF, 0.15)],
        );

  final Paint body;
  final Paint surface;

  static Color _mix(Color a, int argb, double t) =>
      Color.lerp(a, Color(argb), t)!;
}
