import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/theme/game_colors.dart';

/// Paints `GameToggle`: a glass capsule with a brass band that fills with
/// potion as [progress] goes 0 (off) to 1 (on), and a brass knob that rides
/// from left to right.
///
/// Repaints from [progress] directly, so the widget does not rebuild per
/// frame. Paints, shaders and the liquid path are cached; only the path is
/// reset each frame.
class ToggleVialPainter extends CustomPainter {
  ToggleVialPainter({required this.progress, required Color liquid})
    : _liquidColor = liquid,
      super(repaint: progress);

  final Animation<double> progress;
  final Color _liquidColor;

  final Path _liquidPath = Path();
  final Paint _shadow = Paint()
    ..color = GameColors.shadow
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
  final Paint _band = Paint();
  final Paint _glass = Paint();
  final Paint _liquid = Paint();
  final Paint _surface = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;
  final Paint _bubble = Paint();
  final Paint _knobShadow = Paint()..color = const Color(0x66000000);
  final Paint _knob = Paint();
  final Paint _glow = Paint()
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
  final Paint _shine = Paint()..color = const Color(0x59FFFFFF);
  final Paint _rim = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1
    ..color = const Color(0x4DFFFFFF);
  final Paint _spec = Paint()..color = const Color(0xD9FFFFFF);

  Size? _cachedFor;
  late RRect _outer;
  late RRect _inner;
  late RRect _shineRect;
  late double _knobR;

  /// Current fill, 0 off to 1 on. Exposed for tests.
  double get value => progress.value;

  void _layout(Size size) {
    if (_cachedFor == size) return;
    _cachedFor = size;
    final h = size.height;
    final band = h * 0.09;
    _outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(h / 2),
    );
    _inner = _outer.deflate(band);
    _knobR = _inner.height / 2 - h * 0.05;
    _shineRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        _inner.left + _inner.height * 0.45,
        _inner.top + h * 0.07,
        _inner.width - _inner.height * 0.9,
        h * 0.11,
      ),
      Radius.circular(h * 0.06),
    );
    _band.shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [GameColors.brassLight, GameColors.brass, GameColors.brassDark],
    ).createShader(_outer.outerRect);
    _glass.shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF3A1D63), Color(0xFF1C0A36)],
    ).createShader(_inner.outerRect);
    _liquid.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color.lerp(_liquidColor, const Color(0xFFFFFFFF), 0.25)!,
        _liquidColor,
        Color.lerp(_liquidColor, const Color(0xFF000000), 0.35)!,
      ],
      stops: const [0, 0.45, 1],
    ).createShader(_inner.outerRect);
    _surface.color = Color.lerp(_liquidColor, const Color(0xFFFFFFFF), 0.6)!;
    _bubble.color = Color.lerp(
      _liquidColor,
      const Color(0xFFFFFFFF),
      0.7,
    )!.withValues(alpha: 0.7);
    _glow.color = _liquidColor.withValues(alpha: 0.8);
    // Built around the origin so it can be reused while the knob slides.
    _knob.shader = const RadialGradient(
      center: Alignment(-0.45, -0.5),
      radius: 0.9,
      colors: [
        Color(0xFFFFE2A8),
        GameColors.brassLight,
        GameColors.brass,
        GameColors.brassDark,
      ],
      stops: [0, 0.3, 0.7, 1],
    ).createShader(Rect.fromCircle(center: Offset.zero, radius: _knobR));
  }

  @override
  void paint(Canvas canvas, Size size) {
    _layout(size);
    final t = progress.value.clamp(0.0, 1.0);
    final h = size.height;

    // Drop shadow falls down-right: light is top-left.
    canvas
      ..save()
      ..translate(h * 0.04, h * 0.08)
      ..drawRRect(_outer, _shadow)
      ..restore()
      ..drawRRect(_outer, _band)
      ..drawRRect(_inner, _glass);

    if (t > 0.001) {
      canvas
        ..save()
        ..clipRRect(_inner);
      final top = _inner.bottom - _inner.height * 0.86 * t;
      // The surface tilts and ripples while the potion pours in or out.
      final slosh = math.sin(math.pi * t) * h * 0.06;
      final left = _inner.left;
      final right = _inner.right;
      _liquidPath
        ..reset()
        ..moveTo(left, top + slosh)
        ..quadraticBezierTo(
          (left + right) / 2,
          top - slosh * 1.5,
          right,
          top - slosh,
        )
        ..lineTo(right, _inner.bottom)
        ..lineTo(left, _inner.bottom)
        ..close();
      canvas.drawPath(_liquidPath, _liquid);
      _surface.color = _surface.color.withValues(alpha: 0.8 * t);
      canvas
        ..drawLine(
          Offset(left, top + slosh),
          Offset(right, top - slosh),
          _surface,
        )
        ..restore();
      if (t > 0.6) {
        final a = (t - 0.6) / 0.4;
        _bubble.color = _bubble.color.withValues(alpha: 0.7 * a);
        final w = _inner.width;
        canvas
          ..drawCircle(
            Offset(_inner.left + w * 0.22, _inner.bottom - h * 0.16),
            h * 0.035,
            _bubble,
          )
          ..drawCircle(
            Offset(_inner.left + w * 0.34, _inner.bottom - h * 0.3),
            h * 0.025,
            _bubble,
          )
          ..drawCircle(
            Offset(_inner.left + w * 0.48, _inner.bottom - h * 0.2),
            h * 0.03,
            _bubble,
          );
      }
    }

    // Glass front: streak and rim catch the top-left light.
    canvas
      ..drawRRect(_shineRect, _shine)
      ..drawRRect(_inner, _rim);

    // Brass knob.
    final cx =
        _inner.left +
        _inner.height / 2 +
        (_inner.width - _inner.height) * Curves.easeInOut.transform(t);
    final c = Offset(cx, _inner.center.dy);
    if (t > 0.5) {
      _glow.color = _glow.color.withValues(alpha: 0.8 * (t - 0.5) * 2);
      canvas.drawCircle(c, _knobR * 1.15, _glow);
    }
    canvas
      ..drawCircle(c.translate(h * 0.03, h * 0.06), _knobR, _knobShadow)
      ..save()
      ..translate(c.dx, c.dy)
      ..drawCircle(Offset.zero, _knobR, _knob)
      ..drawCircle(Offset(-_knobR * 0.38, -_knobR * 0.42), _knobR * 0.2, _spec)
      ..restore();
  }

  @override
  bool shouldRepaint(ToggleVialPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate._liquidColor != _liquidColor;
}
