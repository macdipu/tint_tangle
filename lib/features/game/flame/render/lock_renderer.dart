import 'dart:ui';

import 'package:tint_tangle/features/game/flame/look/jar_spec.dart';

/// Draws the locked-bottle mechanic: a dark veil over the glass and a
/// padlock in the key color, so the player sees which color opens it.
///
/// Paths and paints are built once; only colors and opacity change per
/// frame.
class LockRenderer {
  LockRenderer([this.jar = JarSpec.flask])
    : _center = Offset(
        (jar.liquidLeft + jar.liquidRight) / 2,
        (jar.liquidTop + jar.liquidBottom) / 2,
      ) {
    final w = (jar.liquidRight - jar.liquidLeft) * 0.62;
    final h = w * 0.78;
    final body = Rect.fromCenter(
      center: _center.translate(0, h * 0.25),
      width: w,
      height: h,
    );
    _body = Path()
      ..addRRect(RRect.fromRectAndRadius(body, Radius.circular(w * 0.14)));
    final r = w * 0.3;
    _shackle = Path()
      ..moveTo(_center.dx - r, body.top)
      ..lineTo(_center.dx - r, body.top - r * 0.6)
      ..arcToPoint(
        Offset(_center.dx + r, body.top - r * 0.6),
        radius: Radius.circular(r),
      )
      ..lineTo(_center.dx + r, body.top);
    final k = w * 0.09;
    _keyhole = Path()
      ..addOval(
        Rect.fromCircle(center: body.center.translate(0, -k * 0.6), radius: k),
      )
      ..addRect(
        Rect.fromLTRB(
          body.center.dx - k * 0.45,
          body.center.dy - k * 0.6,
          body.center.dx + k * 0.45,
          body.center.dy + k * 1.8,
        ),
      );
    _shackleOutline.strokeWidth = w * 0.24;
    _shackleFill.strokeWidth = w * 0.14;
    _bodyOutline.strokeWidth = w * 0.08;
  }

  final JarSpec jar;
  final Offset _center;
  late final Path _body;
  late final Path _shackle;
  late final Path _keyhole;

  final Paint _veil = Paint();
  final Paint _bodyFill = Paint();
  final Paint _bodyOutline = Paint()..style = PaintingStyle.stroke;
  final Paint _shackleOutline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final Paint _shackleFill = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final Paint _hole = Paint();

  static const _ink = Color(0xFF1A0B2E);
  static const _steel = Color(0xFFE8E2F2);

  /// Draws the lock in [key] color at [opacity] (0 to 1, for the unlock
  /// fade) in the bottle's design space.
  void paint(Canvas canvas, Color key, {double opacity = 1}) {
    if (opacity <= 0) return;
    _veil.color = _ink.withValues(alpha: 0.38 * opacity);
    canvas.drawPath(jar.glass, _veil);
    _shackleOutline.color = _ink.withValues(alpha: opacity);
    _shackleFill.color = _steel.withValues(alpha: opacity);
    _bodyOutline.color = _ink.withValues(alpha: opacity);
    _bodyFill.color = key.withValues(alpha: opacity);
    _hole.color = _ink.withValues(alpha: 0.85 * opacity);
    canvas
      ..drawPath(_shackle, _shackleOutline)
      ..drawPath(_shackle, _shackleFill)
      ..drawPath(_body, _bodyFill)
      ..drawPath(_body, _bodyOutline)
      ..drawPath(_keyhole, _hole);
  }
}
