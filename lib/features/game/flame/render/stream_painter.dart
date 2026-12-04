import 'dart:math' as math;
import 'dart:ui';

import 'package:tint_tangle/features/game/flame/look/look.dart';

/// Draws the falling liquid for a [PourStyle]: body, shine line, optional
/// glow and splash droplets. Shared by the game's stream and the Store
/// preview. Paints are reused, so a frame allocates none.
class StreamPainter {
  StreamPainter([this.style = PourStyle.standard]);

  final PourStyle style;

  /// Splash droplets: each leaves the landing point on its own arc and
  /// loops every [_dropPeriod] seconds, offset by its phase.
  static const _dropPeriod = 0.42;
  static const _dropDx = [-1.6, -0.9, 0.8, 1.5, -0.3, 0.4];
  static const _dropUp = [2.2, 3.0, 2.8, 2.0, 3.6, 3.3];
  static const _dropPhase = [0.0, 0.55, 0.2, 0.75, 0.4, 0.9];

  final Paint _body = Paint()..strokeCap = StrokeCap.round;
  final Paint _shine = Paint()..strokeCap = StrokeCap.round;
  final Paint _halo = Paint()
    ..strokeCap = StrokeCap.round
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
  final Paint _drop = Paint();
  final Paint _glint = Paint();

  static const _glints = 6;
  Color? _dropFor;
  Color _dropColor = const Color(0xFFFFFFFF);

  /// Draws a stream from ([x], [fromY]) down to [toY]. Returns the number of
  /// splash droplets drawn ([splash] false skips them, e.g. reduce motion).
  int paint(
    Canvas canvas, {
    required double x,
    required double fromY,
    required double toY,
    required double width,
    required Color color,
    required double opacity,
    double time = 0,
    bool splash = true,
  }) {
    if (opacity <= 0.01 || toY <= fromY) return 0;
    final w = width * style.widthScale;
    if (style.glow) {
      _halo
        ..color = color.withValues(alpha: 0.35 * opacity)
        ..strokeWidth = w * 2.2;
      canvas.drawLine(Offset(x, fromY), Offset(x, toY), _halo);
    }
    _body
      ..color = color.withValues(alpha: opacity)
      ..strokeWidth = w;
    _shine
      ..color = const Color(0xFFFFFFFF)
          .withValues(alpha: style.shineOpacity * opacity)
      ..strokeWidth = w * 0.3;
    canvas
      ..drawLine(Offset(x, fromY), Offset(x, toY), _body)
      ..drawLine(
        Offset(x - w * 0.18, fromY),
        Offset(x - w * 0.18, toY),
        _shine,
      );
    if (style.sparkles) {
      // Glints ride down the stream, each on its own phase and side.
      final length = toY - fromY;
      _glint.color = const Color(0xFFFFFFFF).withValues(alpha: 0.9 * opacity);
      for (var i = 0; i < _glints; i++) {
        final k = (time * 1.4 + i / _glints) % 1.0;
        final gx = x + math.sin(i * 1.9) * w * 0.32;
        canvas.drawCircle(
          Offset(gx, fromY + k * length),
          w * (0.16 + 0.08 * (i % 3)),
          _glint,
        );
      }
    }
    if (!splash || !style.splash) return 0;
    if (color != _dropFor) {
      _dropFor = color;
      // Lighter than the liquid, or drops vanish against the same colour.
      _dropColor = Color.lerp(color, const Color(0xFFFFFFFF), 0.45)!;
    }
    // Small droplets hop out where the stream hits the surface.
    for (var i = 0; i < _dropDx.length; i++) {
      final k = (time / _dropPeriod + _dropPhase[i]) % 1.0;
      final dx = x + _dropDx[i] * w * k * 4;
      final dy = toY - _dropUp[i] * w * 9 * k * (1 - k);
      _drop.color = _dropColor.withValues(alpha: opacity * (1 - k));
      canvas.drawCircle(Offset(dx, dy), w * 0.7 * (1 - 0.4 * k), _drop);
    }
    return _dropDx.length;
  }
}
