import 'dart:math' as math;
import 'dart:ui';

import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/core/constants/palette.dart';

import '../art_kit.dart';

const backgroundDesignSize = Size(1080, 1920);

/// Deep purple alchemy-lab backdrop: glow, bokeh, stars, moon, vignette.
void paintBackground(Canvas canvas, Size size) {
  final w = size.width;
  final h = size.height;
  final rng = SeededRng(2026);

  // Base vertical gradient.
  canvas.drawRect(
    Rect.fromLTWH(0, 0, w, h),
    Paint()
      ..shader = Gradient.linear(Offset.zero, Offset(0, h), [
        TintPalette.backgroundTop,
        TintPalette.backgroundBottom,
      ]),
  );

  // Warm magical glow behind the bottles.
  canvas.drawRect(
    Rect.fromLTWH(0, 0, w, h),
    Paint()
      ..shader = Gradient.radial(
        Offset(w * 0.5, h * 0.52),
        w * 0.95,
        [
          alpha(TintPalette.backgroundGlow, 0.55),
          alpha(TintPalette.backgroundGlow, 0.12),
          alpha(TintPalette.backgroundGlow, 0),
        ],
        const [0, 0.55, 1],
      ),
  );

  // Soft bokeh discs.
  const bokehColors = <Color>[
    Color(0xFFB57BFF),
    Color(0xFFFF8FD8),
    Color(0xFF7BB8FF),
  ];
  for (var i = 0; i < 22; i++) {
    final r = 24 + rng.nextDouble() * 90;
    final c = Offset(rng.nextDouble() * w, rng.nextDouble() * h);
    final color = bokehColors[rng.nextInt(bokehColors.length)];
    canvas
      ..drawCircle(
        c,
        r,
        Paint()
          ..color = alpha(color, 0.035 + rng.nextDouble() * 0.04)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      )
      ..drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = alpha(color, 0.05),
      );
  }

  // Tiny stars.
  for (var i = 0; i < 170; i++) {
    final c = Offset(rng.nextDouble() * w, rng.nextDouble() * h);
    final r = 0.8 + rng.nextDouble() * 1.8;
    canvas.drawCircle(
      c,
      r,
      Paint()..color = alpha(white, 0.25 + rng.nextDouble() * 0.6),
    );
  }

  // Sparkle stars with four points.
  for (var i = 0; i < 12; i++) {
    final c = Offset(
      40 + rng.nextDouble() * (w - 80),
      40 + rng.nextDouble() * (h * 0.55),
    );
    _sparkle(
      canvas,
      c,
      9 + rng.nextDouble() * 15,
      i.isEven ? white : const Color(0xFFFFE9A8),
    );
  }

  // Crescent moon, top left.
  const moonCenter = Offset(210, 250);
  canvas.drawCircle(
    moonCenter,
    110,
    Paint()
      ..color = alpha(const Color(0xFFFFE9A8), 0.14)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40),
  );
  final crescent = Path.combine(
    PathOperation.difference,
    Path()..addOval(Rect.fromCircle(center: moonCenter, radius: 62)),
    Path()..addOval(
      Rect.fromCircle(center: moonCenter + const Offset(30, -16), radius: 54),
    ),
  );
  canvas
    ..drawPath(
      crescent,
      Paint()
        ..shader = Gradient.linear(
          moonCenter + const Offset(-60, -60),
          moonCenter + const Offset(40, 60),
          [const Color(0xFFFFF4CC), const Color(0xFFE9C46A)],
        ),
    )
    ..drawPath(
      crescent,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = alpha(white, 0.5),
    );

  // Vignette to focus the eye on the center.
  canvas.drawRect(
    Rect.fromLTWH(0, 0, w, h),
    Paint()
      ..shader = Gradient.radial(
        Offset(w / 2, h * 0.5),
        math.sqrt(w * w + h * h) * 0.55,
        [alpha(black, 0), alpha(black, 0.5)],
        const [0.55, 1],
      ),
  );
}

void _sparkle(Canvas canvas, Offset c, double r, Color color) {
  final path = Path()
    ..moveTo(c.dx, c.dy - r)
    ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
    ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
    ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
    ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
    ..close();
  canvas
    ..drawCircle(
      c,
      r * 0.9,
      Paint()
        ..color = alpha(color, 0.18)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.6),
    )
    ..drawPath(path, Paint()..color = alpha(color, 0.9));
}
