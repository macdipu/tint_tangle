import 'dart:math' as math;
import 'dart:ui';

import 'package:tint_tangle/features/game/flame/render/bottle_geometry.dart';
import 'package:tint_tangle/features/game/flame/render/liquid_layer.dart';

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
  /// tilts: pass the negative of the bottle's angle.
  void paint(
    Canvas canvas,
    List<LiquidLayer> layers, {
    double counterRotation = 0,
  }) {
    if (layers.isEmpty) return;
    canvas
      ..save()
      ..clipPath(_glass);

    final tilted = counterRotation != 0;
    if (tilted) {
      canvas
        ..translate(_cx, _columnMidY)
        ..rotate(counterRotation)
        ..translate(-_cx, -_columnMidY);
    }
    // When tilted the column can leave the glass corners; overdraw and let
    // the clip trim it.
    final padX = tilted ? 90.0 : 0.0;
    final padBottom = tilted ? 90.0 : 0.0;

    var yBottom = _G.liquidBottom;
    var drawn = 0;
    for (var i = 0; i < layers.length; i++) {
      final layer = layers[i];
      final height = layer.amount * _G.layerHeight;
      if (height <= 0.01) continue;
      final yTop = yBottom - height;
      final paints = _paintsFor(layer.color);
      final bottomExtra = drawn == 0 ? padBottom : 0.0;

      final body = Rect.fromLTRB(
        _G.liquidLeft - padX,
        yTop,
        _G.liquidRight + padX,
        yBottom + bottomExtra,
      );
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
