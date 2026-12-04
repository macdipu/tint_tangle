import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/theme/game_colors.dart';

/// Paints `ProgressTube`: a horizontal glass tube with brass end caps,
/// filled from the left with potion up to [fill].
///
/// [slosh] runs 0 to 1 after each change and drives a damped wobble of the
/// liquid front; at 1 (or when never started) the front is still.
/// Repaints from the animations, so the widget does not rebuild per frame.
/// Paints and shaders are cached per size; the liquid path is reset, not
/// reallocated.
class ProgressTubePainter extends CustomPainter {
  ProgressTubePainter({
    required this.fill,
    required this.slosh,
    required Color liquid,
  }) : _liquidColor = liquid,
       super(repaint: Listenable.merge([fill, slosh]));

  final Animation<double> fill;
  final Animation<double> slosh;
  final Color _liquidColor;

  /// Current drawn fill, 0 to 1. Exposed for tests.
  double get value => fill.value;

  final Path _liquidPath = Path();
  final Paint _shadow = Paint()
    ..color = GameColors.shadow
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
  final Paint _glass = Paint();
  final Paint _liquid = Paint();
  final Paint _front = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final Paint _bubble = Paint();
  final Paint _shine = Paint()..color = const Color(0x66FFFFFF);
  final Paint _rim = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2
    ..color = const Color(0x59FFFFFF);
  final Paint _cap = Paint();
  final Paint _capEdge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1
    ..color = GameColors.outline;

  Size? _cachedFor;
  late RRect _tube;
  late RRect _shineRect;
  late RRect _capLeft;
  late RRect _capRight;
  late Rect _inner;

  void _layout(Size size) {
    if (_cachedFor == size) return;
    _cachedFor = size;
    final h = size.height;
    final capW = h * 0.42;
    _capLeft = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, capW, h),
      Radius.circular(h * 0.22),
    );
    _capRight = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width - capW, 0, capW, h),
      Radius.circular(h * 0.22),
    );
    final tubeRect = Rect.fromLTRB(
      capW * 0.6,
      h * 0.12,
      size.width - capW * 0.6,
      h * 0.88,
    );
    _tube = RRect.fromRectAndRadius(
      tubeRect,
      Radius.circular(tubeRect.height / 2),
    );
    _inner = tubeRect.deflate(h * 0.07);
    _shineRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        tubeRect.left + tubeRect.height * 0.5,
        tubeRect.top + h * 0.1,
        tubeRect.width - tubeRect.height,
        h * 0.12,
      ),
      Radius.circular(h * 0.06),
    );
    _glass.shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF3A1D63), Color(0xFF1C0A36)],
    ).createShader(tubeRect);
    _liquid.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color.lerp(_liquidColor, const Color(0xFFFFFFFF), 0.3)!,
        _liquidColor,
        Color.lerp(_liquidColor, const Color(0xFF000000), 0.35)!,
      ],
      stops: const [0, 0.4, 1],
    ).createShader(tubeRect);
    _front
      ..strokeWidth = h * 0.06
      ..color = Color.lerp(
        _liquidColor,
        const Color(0xFFFFFFFF),
        0.55,
      )!.withValues(alpha: 0.8);
    _bubble.color = const Color(0x8CFFFFFF);
    _cap.shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        GameColors.brassLight,
        Color(0xFFFFE2A8),
        GameColors.brass,
        GameColors.brassDark,
      ],
      stops: [0, 0.25, 0.6, 1],
    ).createShader(Offset.zero & size);
  }

  @override
  void paint(Canvas canvas, Size size) {
    _layout(size);
    final h = size.height;
    final t = fill.value.clamp(0.0, 1.0);

    canvas
      ..save()
      ..translate(h * 0.05, h * 0.1)
      ..drawRRect(_tube, _shadow)
      ..restore()
      ..drawRRect(_tube, _glass);

    if (t > 0.001) {
      final x =
          _inner.left -
          _inner.height * 0.5 +
          (_inner.width + _inner.height * 0.5) * t;
      // Damped slosh: strong right after a change, still after ~1.5 s.
      final s = slosh.value;
      final damp = (1 - s) * (1 - s);
      final amp = h * 0.16 * damp * math.sin(s * math.pi * 10);
      final top = _inner.top;
      final bottom = _inner.bottom;
      final mid = (top + bottom) / 2;
      _liquidPath
        ..reset()
        ..moveTo(_tube.left, top - 2)
        ..lineTo(x + amp, top - 2)
        ..quadraticBezierTo(x - amp * 2, mid, x + amp, bottom + 2)
        ..lineTo(_tube.left, bottom + 2)
        ..close();
      canvas
        ..save()
        ..clipRRect(_tube.deflate(h * 0.07))
        ..drawPath(_liquidPath, _liquid);
      if (t < 0.999) {
        // Bright meniscus along the liquid front.
        canvas.drawLine(
          Offset(x + amp * 0.6, top + h * 0.06),
          Offset(x + amp * 0.6, bottom - h * 0.06),
          _front,
        );
      }
      // A few bubbles that only show once the liquid reaches them.
      final w = _inner.width;
      for (var i = 0; i < 3; i++) {
        final bx = _inner.left + w * (0.12 + i * 0.27);
        if (bx > x - h * 0.3) break;
        canvas.drawCircle(
          Offset(bx, mid + (i.isEven ? h * 0.1 : -h * 0.06)),
          h * (0.05 + i % 2 * 0.02),
          _bubble,
        );
      }
      canvas.restore();
    }

    // Glass front catches the top-left light.
    canvas
      ..drawRRect(_shineRect, _shine)
      ..drawRRect(_tube, _rim)
      ..drawRRect(_capLeft, _cap)
      ..drawRRect(_capLeft, _capEdge)
      ..drawRRect(_capRight, _cap)
      ..drawRRect(_capRight, _capEdge);
  }

  @override
  bool shouldRepaint(ProgressTubePainter oldDelegate) =>
      oldDelegate.fill != fill ||
      oldDelegate.slosh != slosh ||
      oldDelegate._liquidColor != _liquidColor;
}
