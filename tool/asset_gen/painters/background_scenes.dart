import 'dart:math' as math;
import 'dart:ui';

import 'package:tint_engine/tint_engine.dart';

import '../art_kit.dart';

// Scene props for the shop backgrounds. Everything sits along the edges,
// the top and the floor: the middle band (about 35-75% of the height) holds
// the bottles and stays calm so the liquids read clearly. Phones crop about
// 10% off each side of the 1080 wide design, so nothing important lives in
// the outer 110 px.

/// Enchanted Forest: pine walls, a far tree line, hanging vines, fireflies.
void paintForestScene(Canvas canvas, Size size, Color glow) {
  final w = size.width;
  final h = size.height;
  final rng = SeededRng(311);

  // A few cold stars through the canopy gap.
  for (var i = 0; i < 45; i++) {
    final c = Offset(
      200 + rng.nextDouble() * (w - 400),
      rng.nextDouble() * h * 0.28,
    );
    canvas.drawCircle(
      c,
      0.8 + rng.nextDouble() * 1.4,
      Paint()..color = alpha(white, 0.2 + rng.nextDouble() * 0.45),
    );
  }

  // Far tree line, misty, then a nearer and darker one.
  _treeLine(
    canvas,
    w,
    baseY: h,
    minH: 260,
    maxH: 420,
    step: 70,
    color: alpha(const Color(0xFF12523C), 0.55),
    rng: rng,
  );
  _mist(canvas, Rect.fromLTWH(0, h - 520, w, 260), glow, 0.12);
  _treeLine(
    canvas,
    w,
    baseY: h + 20,
    minH: 170,
    maxH: 280,
    step: 95,
    color: const Color(0xFF051A11),
    rng: rng,
  );

  // Tall pines framing both sides.
  final wall = Paint()..color = const Color(0xFF041309);
  for (final x in const [70.0, 190.0, 900.0, 1020.0]) {
    final height = h * (0.78 + rng.nextDouble() * 0.12);
    canvas.drawPath(
      _pine(x, h + 10, 150 + rng.nextDouble() * 40, height),
      wall,
    );
  }

  // Vines hanging from the top corners, with small leaves.
  final vine = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 5
    ..strokeCap = StrokeCap.round
    ..color = const Color(0xFF0B3322);
  final leaf = Paint()..color = const Color(0xFF16603F);
  for (var i = 0; i < 7; i++) {
    final left = i < 4;
    final x = left ? 120 + i * 70.0 : w - 120 - (i - 4) * 80.0;
    final len = 160 + rng.nextDouble() * 260;
    final sway = (rng.nextDouble() - 0.5) * 60;
    final path = Path()
      ..moveTo(x, -10)
      ..quadraticBezierTo(x + sway, len * 0.5, x + sway * 0.4, len);
    canvas.drawPath(path, vine);
    for (var t = 0.15; t < 1; t += 0.14) {
      final m = path.computeMetrics().first.getTangentForOffset(
        path.computeMetrics().first.length * t,
      )!;
      final side = (t * 100).round().isEven ? 1.0 : -1.0;
      canvas
        ..save()
        ..translate(m.position.dx, m.position.dy)
        ..rotate(side * 0.8)
        ..drawOval(
          Rect.fromCenter(center: Offset(side * 12, 0), width: 26, height: 12),
          leaf,
        )
        ..restore();
    }
  }

  // Fireflies: warm dots with a soft halo, mostly low and to the sides.
  for (var i = 0; i < 38; i++) {
    final side = rng.nextDouble() < 0.5;
    final x = side
        ? 120 + rng.nextDouble() * 260
        : w - 120 - rng.nextDouble() * 260;
    final y = h * (0.15 + rng.nextDouble() * 0.8);
    final c = Offset(i.isEven ? x : 160 + rng.nextDouble() * (w - 320), y);
    final r = 2.5 + rng.nextDouble() * 3;
    canvas
      ..drawCircle(
        c,
        r * 5,
        Paint()
          ..color = alpha(const Color(0xFFD9FF7B), 0.16)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 3),
      )
      ..drawCircle(c, r, Paint()..color = const Color(0xFFF4FFC2));
  }
}

/// Deep Ocean: light shafts from the surface, caustics, bubbles, kelp,
/// coral and a sandy floor.
void paintOceanScene(Canvas canvas, Size size, Color glow) {
  final w = size.width;
  final h = size.height;
  final rng = SeededRng(523);

  // Light shafts fanning down from the surface.
  for (var i = 0; i < 6; i++) {
    final top = 120 + i * 170.0 + rng.nextDouble() * 60;
    final spread = 120 + rng.nextDouble() * 160;
    final shaft = Path()
      ..moveTo(top - 30, -20)
      ..lineTo(top + 30, -20)
      ..lineTo(top + spread, h * 0.8)
      ..lineTo(top - spread * 0.4, h * 0.8)
      ..close();
    canvas.drawPath(
      shaft,
      Paint()
        ..shader = Gradient.linear(Offset(top, 0), Offset(top, h * 0.8), [
          alpha(const Color(0xFFBFF4FF), 0.16),
          alpha(const Color(0xFFBFF4FF), 0),
        ])
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
  }

  // Rippling caustic lines near the surface.
  final ripple = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..color = alpha(const Color(0xFFBFF4FF), 0.12);
  for (var row = 0; row < 5; row++) {
    final y = 40 + row * 46.0;
    final phase = rng.nextDouble() * math.pi * 2;
    final path = Path()..moveTo(0, y);
    for (var x = 0.0; x <= w; x += 20) {
      path.lineTo(x, y + math.sin(x / 70 + phase) * 10);
    }
    canvas.drawPath(path, ripple);
  }

  // Sand floor with a soft crest.
  final floorTop = h - 210;
  final sand = Path()..moveTo(0, h);
  sand.lineTo(0, floorTop + 40);
  for (var x = 0.0; x <= w; x += 40) {
    sand.lineTo(x, floorTop + 30 + math.sin(x / 160) * 28);
  }
  sand
    ..lineTo(w, h)
    ..close();
  canvas.drawPath(
    sand,
    Paint()
      ..shader = Gradient.linear(Offset(0, floorTop), Offset(0, h), const [
        Color(0xFF16405E),
        Color(0xFF071A2C),
      ]),
  );

  // Coral fans and kelp blades from the floor, at the sides.
  for (final x in const [150.0, 930.0]) {
    _coral(canvas, Offset(x, floorTop + 50), const Color(0xFF8A3B6E), rng);
  }
  final kelpColors = [const Color(0xFF0E5A4E), const Color(0xFF093F3A)];
  for (var i = 0; i < 12; i++) {
    final left = i < 6;
    final x = left ? 90 + i * 45.0 : w - 90 - (i - 6) * 45.0;
    final height = 380 + rng.nextDouble() * 420;
    _kelp(
      canvas,
      Offset(x, h - 120),
      height,
      kelpColors[i % 2],
      sway: (rng.nextDouble() - 0.5) * 120,
    );
  }

  // Small fish silhouettes in the upper water.
  final fish = Paint()..color = alpha(const Color(0xFF041225), 0.55);
  for (var i = 0; i < 5; i++) {
    final c = Offset(
      180 + rng.nextDouble() * (w - 360),
      h * (0.12 + rng.nextDouble() * 0.16),
    );
    final s = 18 + rng.nextDouble() * 16;
    final dir = i.isEven ? 1.0 : -1.0;
    canvas.drawPath(
      Path()
        ..addOval(Rect.fromCenter(center: c, width: s * 2.4, height: s))
        ..moveTo(c.dx - dir * s * 1.1, c.dy)
        ..lineTo(c.dx - dir * s * 1.9, c.dy - s * 0.6)
        ..lineTo(c.dx - dir * s * 1.9, c.dy + s * 0.6)
        ..close(),
      fish,
    );
  }

  // Bubbles rising in loose columns, mostly at the sides.
  for (var i = 0; i < 46; i++) {
    final column = i % 4;
    final baseX = const [170.0, 300.0, 790.0, 920.0][column];
    final c = Offset(
      baseX + (rng.nextDouble() - 0.5) * 90,
      h * (0.08 + rng.nextDouble() * 0.82),
    );
    _bubble(canvas, c, 4 + rng.nextDouble() * 18);
  }
}

/// Sunset Cellar: a stone arch frames a low sun over dunes, with
/// cloud streaks and birds, seen from a dark cellar floor.
void paintSunsetScene(Canvas canvas, Size size, Color glow) {
  final w = size.width;
  final h = size.height;
  final rng = SeededRng(737);

  // Big low sun sinking behind the dunes.
  final sunC = Offset(w * 0.5, h * 0.73);
  const sunR = 260.0;
  canvas.drawCircle(
    sunC,
    sunR * 1.5,
    Paint()
      ..color = alpha(const Color(0xFFFFB25C), 0.18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 80),
  );
  canvas.drawCircle(
    sunC,
    sunR,
    Paint()
      ..shader = Gradient.linear(
        sunC.translate(0, -sunR),
        sunC.translate(0, sunR),
        [
          alpha(const Color(0xFFFFE29A), 0.55),
          alpha(const Color(0xFFFF6F61), 0.42),
        ],
      ),
  );

  // Cloud streaks across the sky.
  for (var i = 0; i < 7; i++) {
    final y = h * (0.08 + rng.nextDouble() * 0.4);
    final x = rng.nextDouble() * w;
    final len = 220 + rng.nextDouble() * 320;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x, y),
          width: len,
          height: 18 + rng.nextDouble() * 16,
        ),
        const Radius.circular(20),
      ),
      Paint()
        ..color = alpha(
          i.isEven ? const Color(0xFFFF9E80) : const Color(0xFFFFC6A0),
          0.22,
        )
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
  }

  // Birds: small gull marks high in the sky.
  final bird = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4
    ..strokeCap = StrokeCap.round
    ..color = alpha(const Color(0xFF2A0B25), 0.7);
  for (var i = 0; i < 5; i++) {
    final c = Offset(
      300 + rng.nextDouble() * (w - 600),
      h * (0.14 + rng.nextDouble() * 0.12),
    );
    final s = 12 + rng.nextDouble() * 10;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - s, c.dy)
        ..quadraticBezierTo(c.dx - s * 0.5, c.dy - s * 0.7, c.dx, c.dy)
        ..quadraticBezierTo(c.dx + s * 0.5, c.dy - s * 0.7, c.dx + s, c.dy),
      bird,
    );
  }

  // Dunes, far then near.
  _dunes(canvas, w, h, top: h - 470, color: const Color(0xFF5A1A45), rng: rng);
  _dunes(canvas, w, h, top: h - 330, color: const Color(0xFF2E0B28), rng: rng);

  // Cellar floor in front of the view.
  canvas.drawRect(
    Rect.fromLTWH(0, h - 170, w, 170),
    Paint()
      ..shader = Gradient.linear(Offset(0, h - 170), Offset(0, h), const [
        Color(0xFF2A0F1E),
        Color(0xFF12050D),
      ]),
  );

  // Stone arch framing the view.
  _arch(canvas, w, h);
}

void _treeLine(
  Canvas canvas,
  double w, {
  required double baseY,
  required double minH,
  required double maxH,
  required double step,
  required Color color,
  required SeededRng rng,
}) {
  final paint = Paint()..color = color;
  for (var x = -step / 2; x < w + step; x += step) {
    final height = minH + rng.nextDouble() * (maxH - minH);
    canvas.drawPath(
      _pine(x + rng.nextDouble() * step * 0.4, baseY, step * 1.3, height),
      paint,
    );
  }
}

/// A pine silhouette: stacked tiers on a short trunk.
Path _pine(double cx, double baseY, double width, double height) {
  final path = Path()
    ..addRect(
      Rect.fromLTWH(
        cx - width * 0.05,
        baseY - height * 0.12,
        width * 0.1,
        height * 0.12,
      ),
    );
  const tiers = 4;
  for (var i = 0; i < tiers; i++) {
    final t = i / tiers;
    final bottom = baseY - height * (0.08 + t * 0.7);
    final half = width * 0.5 * (1 - t * 0.6);
    final top = bottom - height * 0.34;
    path
      ..moveTo(cx - half, bottom)
      ..quadraticBezierTo(cx - half * 0.3, bottom - height * 0.05, cx, top)
      ..quadraticBezierTo(
        cx + half * 0.3,
        bottom - height * 0.05,
        cx + half,
        bottom,
      )
      ..close();
  }
  return path;
}

void _mist(Canvas canvas, Rect r, Color glow, double opacity) {
  canvas.drawRect(
    r,
    Paint()
      ..shader = Gradient.linear(
        r.topCenter,
        r.bottomCenter,
        [alpha(glow, 0), alpha(glow, opacity), alpha(glow, 0)],
        const [0, 0.5, 1],
      ),
  );
}

void _kelp(
  Canvas canvas,
  Offset base,
  double height,
  Color color, {
  required double sway,
}) {
  final top = base.translate(sway, -height);
  final path = Path()
    ..moveTo(base.dx - 9, base.dy)
    ..cubicTo(
      base.dx - 9 - sway * 0.6,
      base.dy - height * 0.35,
      top.dx + sway * 0.4 - 6,
      base.dy - height * 0.7,
      top.dx,
      top.dy,
    )
    ..cubicTo(
      top.dx + sway * 0.4 + 6,
      base.dy - height * 0.7,
      base.dx + 9 - sway * 0.6,
      base.dy - height * 0.35,
      base.dx + 9,
      base.dy,
    )
    ..close();
  canvas.drawPath(path, Paint()..color = color);
}

void _coral(Canvas canvas, Offset base, Color color, SeededRng rng) {
  final paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..color = color;
  void branch(Offset from, double angle, double len, double width, int depth) {
    final to = from + Offset(math.cos(angle), math.sin(angle)) * len;
    paint.strokeWidth = width;
    canvas.drawLine(from, to, paint);
    if (depth == 0) return;
    final spread = 0.35 + rng.nextDouble() * 0.25;
    branch(to, angle - spread, len * 0.72, width * 0.7, depth - 1);
    branch(to, angle + spread, len * 0.72, width * 0.7, depth - 1);
  }

  branch(base, -math.pi / 2, 110, 18, 4);
}

void _bubble(Canvas canvas, Offset c, double r) {
  canvas
    ..drawCircle(c, r, Paint()..color = alpha(const Color(0xFFBFF4FF), 0.06))
    ..drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, r * 0.14)
        ..color = alpha(const Color(0xFFBFF4FF), 0.4),
    )
    ..drawCircle(
      c.translate(-r * 0.35, -r * 0.35),
      r * 0.22,
      Paint()..color = alpha(white, 0.6),
    );
}

void _dunes(
  Canvas canvas,
  double w,
  double h, {
  required double top,
  required Color color,
  required SeededRng rng,
}) {
  final phase = rng.nextDouble() * math.pi * 2;
  final path = Path()..moveTo(0, h);
  for (var x = 0.0; x <= w; x += 30) {
    path.lineTo(x, top + 40 + math.sin(x / 210 + phase) * 45);
  }
  path
    ..lineTo(w, h)
    ..close();
  canvas.drawPath(path, Paint()..color = color);
}

/// Dark stone archway along the top and both sides, with mortar lines.
void _arch(Canvas canvas, double w, double h) {
  const thick = 180.0;
  final outer = Path()..addRect(Rect.fromLTWH(-20, -20, w + 40, h + 40));
  final innerTop = h * 0.12;
  final opening = Path()
    ..moveTo(thick, h + 20)
    ..lineTo(thick, innerTop + (w / 2 - thick))
    ..arcToPoint(
      Offset(w - thick, innerTop + (w / 2 - thick)),
      radius: Radius.circular(w / 2 - thick),
    )
    ..lineTo(w - thick, h + 20)
    ..close();
  final stone = Path.combine(PathOperation.difference, outer, opening);
  canvas
    ..drawPath(
      stone,
      Paint()
        ..shader = Gradient.linear(Offset.zero, Offset(0, h), const [
          Color(0xFF2B1328),
          Color(0xFF14070F),
        ]),
    )
    // Inner rim light from the sunset.
    ..drawPath(
      opening,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = alpha(const Color(0xFFFF9E6B), 0.45),
    );

  // Mortar: horizontal courses on the pillars, radial joints on the arch.
  final mortar = Paint()
    ..strokeWidth = 3
    ..color = alpha(const Color(0xFF4A2440), 0.8);
  final springY = innerTop + (w / 2 - thick);
  for (var y = springY + 60; y < h; y += 90) {
    canvas
      ..drawLine(Offset(0, y), Offset(thick, y), mortar)
      ..drawLine(Offset(w - thick, y), Offset(w, y), mortar);
  }
  // A ring of arch stones (voussoirs) just outside the opening.
  final centre = Offset(w / 2, springY);
  final r1 = w / 2 - thick;
  const ring = 64.0;
  canvas.drawArc(
    Rect.fromCircle(center: centre, radius: r1 + ring),
    math.pi,
    math.pi,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = mortar.color,
  );
  for (var i = 1; i < 12; i++) {
    final a = math.pi + i * math.pi / 12;
    final dir = Offset(math.cos(a), math.sin(a));
    canvas.drawLine(centre + dir * r1, centre + dir * (r1 + ring), mortar);
  }
}
