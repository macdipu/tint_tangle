import 'dart:ui';

import 'package:tint_tangle/features/game/flame/look/jar_spec.dart';

/// Draws the small-bottle mechanic: a cork plug filling the top layer slot
/// inside the glass, so the bottle visibly holds one layer less.
///
/// Built once per jar; drawing allocates nothing.
class PlugRenderer {
  PlugRenderer([this.jar = JarSpec.flask]) {
    final top = jar.liquidTop;
    final bottom = top + jar.layerHeight;
    _rect = Rect.fromLTRB(jar.liquidLeft, top, jar.liquidRight, bottom);
    _wood.shader = Gradient.linear(
      Offset(_rect.left, 0),
      Offset(_rect.right, 0),
      const [Color(0xFF8A5E32), Color(0xFFE3B779), Color(0xFFB4824A)],
      const [0, 0.35, 1],
    );
    final h = _rect.height;
    _grain = Path();
    for (final f in [0.3, 0.55, 0.8]) {
      _grain
        ..moveTo(_rect.left, bottom - h * f)
        ..quadraticBezierTo(
          _rect.center.dx,
          bottom - h * f - h * 0.08,
          _rect.right,
          bottom - h * f,
        );
    }
    _edge = Rect.fromLTRB(_rect.left, bottom - h * 0.12, _rect.right, bottom);
  }

  final JarSpec jar;
  late final Rect _rect;
  late final Path _grain;
  late final Rect _edge;

  final Paint _wood = Paint();
  final Paint _lines = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..color = const Color(0x665A3A1C);
  final Paint _shadow = Paint()..color = const Color(0x993B2410);

  /// Draws the plug in the bottle's design space.
  void paint(Canvas canvas) {
    canvas
      ..save()
      ..clipPath(jar.glass)
      ..drawRect(_rect, _wood)
      ..drawPath(_grain, _lines)
      ..drawRect(_edge, _shadow)
      ..restore();
  }
}
