import 'dart:math' as math;
import 'dart:ui';

import 'package:tint_tangle/features/game/flame/look/jar_spec.dart';
import 'package:tint_tangle/features/game/flame/render/liquid_layer.dart';
import 'package:tint_tangle/features/game/flame/render/tilted_liquid.dart';

/// Shading of the liquid. The palette colour itself never changes (D11).
enum LiquidFinish {
  /// Glossy cylinder with a bright centre band (default).
  glossy,

  /// Soft matte, lit from the rim.
  velvet,

  /// Bright glowing core, as if lit from inside.
  luminous,
}

/// Draws liquid inside a bottle with a 3D cylinder look.
///
/// Paints and shaders are built once per color and reused, so drawing a frame
/// allocates no paints. Used by the game and by the offline asset tool.
class LiquidRenderer {
  LiquidRenderer([this.jar = JarSpec.flask, this.finish = LiquidFinish.glossy])
    : _cx = jar.columnCenterX,
      _rx = jar.columnRadiusX,
      _columnMidY = jar.columnMidY,
      _glass = jar.glass,
      _bottleBounds = Offset.zero & jar.designSize,
      _tilt = TiltedLiquid(jar),
      _depth = Paint()
        ..shader = Gradient.linear(
          Offset(0, jar.liquidTop),
          Offset(0, jar.liquidBottom + jar.surfaceRadiusY),
          const [Color(0x1AFFFFFF), Color(0x00000000), Color(0x2E000000)],
          const [0, 0.5, 1],
        );

  final JarSpec jar;

  /// How the liquid is shaded; colours stay the palette's.
  final LiquidFinish finish;
  final double _cx;
  final double _rx;
  final double _columnMidY;
  final Path _glass;

  final Map<Color, _ColorPaints> _byColor = {};

  final Paint _depth;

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

    var yBottom = jar.liquidBottom;
    var drawn = 0;
    for (var i = 0; i < layers.length; i++) {
      final layer = layers[i];
      final height = layer.amount * jar.layerHeight;
      if (height <= 0.01) continue;
      final yTop = yBottom - height;
      final paints = _paintsFor(layer.color);

      final body = Rect.fromLTRB(
        jar.liquidLeft,
        yTop,
        jar.liquidRight,
        yBottom,
      );
      final lowerEllipse = Rect.fromCenter(
        center: Offset(_cx, yBottom),
        width: _rx * 2,
        height: jar.surfaceRadiusY * 2,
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
        center: Offset(_cx, 0),
        width: _rx * 2,
        height: jar.surfaceRadiusY * 2,
      );
      final topColor = layers
          .lastWhere((l) => l.amount * jar.layerHeight > 0.01)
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

  final Rect _bottleBounds;
  final TiltedLiquid _tilt;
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
      ..clipPath(jar.inside)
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
      if (layer.amount * jar.layerHeight <= 0.01) continue;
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
        yBottom - jar.surfaceRadiusY,
        _span[1],
        yBottom + jar.surfaceRadiusY,
      );
      canvas
        ..drawOval(surface, _paintsFor(topColor).surface)
        ..drawOval(surface, _surfaceEdge);
    }
    canvas.restore();
  }

  _ColorPaints _paintsFor(Color c) => _byColor.putIfAbsent(
    c,
    () => switch (finish) {
      LiquidFinish.glossy => _ColorPaints(c, jar),
      LiquidFinish.velvet => _ColorPaints.velvet(c, jar),
      LiquidFinish.luminous => _ColorPaints.luminous(c, jar),
    },
  );
}

class _ColorPaints {
  _ColorPaints(Color c, JarSpec jar)
    : body = Paint()
        ..shader = Gradient.linear(
          Offset(jar.liquidLeft, 0),
          Offset(jar.liquidRight, 0),
          // Lit from the top left: the bright band sits left of centre and
          // the far side falls off further, so the column reads round.
          [
            _mix(c, 0xFF000000, 0.34),
            c,
            _mix(c, 0xFFFFFFFF, 0.30),
            c,
            _mix(c, 0xFF000000, 0.24),
            _mix(c, 0xFF000000, 0.50),
          ],
          const [0, 0.14, 0.34, 0.6, 0.86, 1],
        ),
      surface = Paint()
        ..shader = Gradient.radial(
          Offset(jar.columnCenterX - 30, -2),
          jar.columnRadiusX,
          [_mix(c, 0xFFFFFFFF, 0.55), _mix(c, 0xFFFFFFFF, 0.15)],
        );

  // Velvet: lit from the rim instead of a glossy centre band, so edges
  // glow softly, and a flat pale top. Hue stays the palette colour.
  _ColorPaints.velvet(Color c, JarSpec jar)
    : body = Paint()
        ..shader = Gradient.linear(
          Offset(jar.liquidLeft, 0),
          Offset(jar.liquidRight, 0),
          [
            _mix(c, 0xFFFFFFFF, 0.3),
            _mix(c, 0xFF000000, 0.06),
            _mix(c, 0xFF000000, 0.12),
            _mix(c, 0xFF000000, 0.06),
            _mix(c, 0xFFFFFFFF, 0.24),
          ],
          const [0, 0.14, 0.5, 0.86, 1],
        ),
      surface = Paint()..color = _mix(c, 0xFFFFFFFF, 0.35);

  // Luminous: a bright core fading to deeper edges, and a glowing top.
  _ColorPaints.luminous(Color c, JarSpec jar)
    : body = Paint()
        ..shader = Gradient.linear(
          Offset(jar.liquidLeft, 0),
          Offset(jar.liquidRight, 0),
          [
            _mix(c, 0xFF000000, 0.3),
            _mix(c, 0xFFFFFFFF, 0.12),
            _mix(c, 0xFFFFFFFF, 0.42),
            _mix(c, 0xFFFFFFFF, 0.12),
            _mix(c, 0xFF000000, 0.3),
          ],
          const [0, 0.28, 0.5, 0.72, 1],
        ),
      surface = Paint()
        ..shader = Gradient.radial(
          Offset(jar.columnCenterX, 0),
          jar.columnRadiusX,
          [_mix(c, 0xFFFFFFFF, 0.8), _mix(c, 0xFFFFFFFF, 0.3)],
        );

  final Paint body;
  final Paint surface;

  static Color _mix(Color a, int argb, double t) =>
      Color.lerp(a, Color(argb), t)!;
}
