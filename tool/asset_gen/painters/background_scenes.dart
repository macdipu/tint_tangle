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

/// Moonlit Library: tall bookcases on both walls, an arched window with the
/// moon, candles on the shelves, a wooden floor and drifting dust motes.
void paintLibraryScene(Canvas canvas, Size size, Color glow) {
  final w = size.width;
  final h = size.height;
  final rng = SeededRng(4242);

  _libraryWindow(canvas, w, h);

  // Wooden floor and a round rug in front of the view.
  final floorTop = h - 200;
  canvas.drawRect(
    Rect.fromLTWH(0, floorTop, w, 200),
    Paint()
      ..shader = Gradient.linear(Offset(0, floorTop), Offset(0, h), const [
        Color(0xFF3A2416),
        Color(0xFF1A0F09),
      ]),
  );
  final board = Paint()
    ..strokeWidth = 3
    ..color = alpha(const Color(0xFF120A05), 0.6);
  for (var x = -40.0; x < w + 40; x += 120) {
    canvas.drawLine(Offset(x, floorTop), Offset(x - 60, h), board);
  }
  final rug = Rect.fromCenter(
    center: Offset(w / 2, h - 70),
    width: w * 0.7,
    height: 120,
  );
  canvas
    ..drawOval(rug, Paint()..color = alpha(const Color(0xFF5B1F3A), 0.85))
    ..drawOval(
      rug.deflate(16),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = alpha(const Color(0xFFE0B25C), 0.55),
    );

  _bookcase(
    canvas,
    Rect.fromLTWH(-20, h * 0.04, 270, floorTop - h * 0.04 + 10),
    rng,
  );
  _bookcase(
    canvas,
    Rect.fromLTWH(w - 250, h * 0.04, 270, floorTop - h * 0.04 + 10),
    rng,
  );

  // Warm dust motes in the candle light.
  for (var i = 0; i < 60; i++) {
    final c = Offset(
      120 + rng.nextDouble() * (w - 240),
      h * (0.05 + rng.nextDouble() * 0.8),
    );
    canvas.drawCircle(
      c,
      1.5 + rng.nextDouble() * 2.5,
      Paint()
        ..color = alpha(const Color(0xFFFFE2A0), 0.2 + rng.nextDouble() * 0.4),
    );
  }
}

void _libraryWindow(Canvas canvas, double w, double h) {
  final cx = w / 2;
  const width = 360.0;
  final top = h * 0.05;
  final bottom = h * 0.31;
  final left = cx - width / 2;
  final right = cx + width / 2;
  final springY = top + width / 2;
  final opening = Path()
    ..moveTo(left, bottom)
    ..lineTo(left, springY)
    ..arcToPoint(
      Offset(right, springY),
      radius: const Radius.circular(width / 2),
    )
    ..lineTo(right, bottom)
    ..close();

  // Moonlight spilling into the room.
  canvas.drawPath(
    opening,
    Paint()
      ..color = alpha(const Color(0xFF9FC3FF), 0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 60),
  );
  canvas.drawPath(
    opening,
    Paint()
      ..shader = Gradient.linear(Offset(0, top), Offset(0, bottom), const [
        Color(0xFF2B3D78),
        Color(0xFF16204A),
      ]),
  );
  // Full moon in the upper pane.
  final moon = Offset(cx + 60, top + 120);
  canvas
    ..drawCircle(
      moon,
      70,
      Paint()
        ..color = alpha(const Color(0xFFEAF2FF), 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24),
    )
    ..drawCircle(moon, 46, Paint()..color = const Color(0xFFEFF4FF))
    ..drawCircle(
      moon + const Offset(-12, -8),
      9,
      Paint()..color = alpha(const Color(0xFFB9C6E6), 0.6),
    )
    ..drawCircle(
      moon + const Offset(14, 12),
      6,
      Paint()..color = alpha(const Color(0xFFB9C6E6), 0.5),
    );

  // Wooden frame and mullions.
  final frame = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 22
    ..color = const Color(0xFF3A2416);
  final mullion = Paint()
    ..strokeWidth = 10
    ..color = const Color(0xFF3A2416);
  canvas
    ..drawLine(Offset(cx, top), Offset(cx, bottom), mullion)
    ..drawLine(Offset(left, springY + 40), Offset(right, springY + 40), mullion)
    ..drawLine(
      Offset(left, (springY + bottom) / 2 + 40),
      Offset(right, (springY + bottom) / 2 + 40),
      mullion,
    )
    ..drawPath(opening, frame)
    // Sill.
    ..drawRRect(
      RRect.fromLTRBR(
        left - 40,
        bottom,
        right + 40,
        bottom + 26,
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF4A2E1C),
    );
}

const _bookColors = [
  Color(0xFF7A2E3A),
  Color(0xFF2E4F7A),
  Color(0xFF2F6B4F),
  Color(0xFF7A5A2E),
  Color(0xFF55306E),
  Color(0xFF8A6E3A),
  Color(0xFF3A3A5C),
];

void _bookcase(Canvas canvas, Rect r, SeededRng rng) {
  final wood = Paint()
    ..shader = Gradient.linear(
      r.topLeft,
      r.topRight,
      const [Color(0xFF2A190E), Color(0xFF3F2716), Color(0xFF2A190E)],
      const [0, 0.5, 1],
    );
  canvas
    ..drawRect(r, wood)
    ..drawRect(r.deflate(18), Paint()..color = const Color(0xFF150C06));

  const shelfGap = 250.0;
  final inner = r.deflate(18);
  for (var y = inner.top + shelfGap; y < inner.bottom - 20; y += shelfGap) {
    // A row of books standing on this shelf.
    var x = inner.left + 6;
    while (x < inner.right - 30) {
      final bw = 20 + rng.nextDouble() * 16;
      final bh = 130 + rng.nextDouble() * 80;
      final color = _bookColors[rng.nextInt(_bookColors.length)];
      final book = Rect.fromLTWH(x, y - bh, bw, bh);
      canvas
        ..drawRect(
          book,
          Paint()
            ..shader = Gradient.linear(
              book.topLeft,
              book.topRight,
              [darken(color, 0.35), color, darken(color, 0.25)],
              const [0, 0.4, 1],
            ),
        )
        ..drawLine(
          Offset(x + 3, y - bh * 0.78),
          Offset(x + bw - 3, y - bh * 0.78),
          Paint()
            ..strokeWidth = 3
            ..color = alpha(const Color(0xFFE0B25C), 0.55),
        );
      x += bw + 2 + (rng.nextDouble() < 0.12 ? 18 : 0);
    }
    // The shelf board.
    canvas.drawRect(
      Rect.fromLTWH(r.left, y, r.width, 18),
      Paint()..color = const Color(0xFF4A2E1C),
    );
    // Now and then a candle at the inner end of the shelf.
    if (rng.nextDouble() < 0.5) {
      final inward = r.center.dx < 540;
      final cx = inward ? inner.right - 18 : inner.left + 18;
      _candle(canvas, Offset(cx, y));
    }
  }
}

void _candle(Canvas canvas, Offset base) {
  final body = Rect.fromLTWH(base.dx - 9, base.dy - 46, 18, 46);
  canvas
    ..drawCircle(
      base.translate(0, -60),
      60,
      Paint()
        ..color = alpha(const Color(0xFFFFB347), 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30),
    )
    ..drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(4)),
      Paint()..color = const Color(0xFFF2E6C9),
    )
    ..drawOval(
      Rect.fromCenter(center: base.translate(0, -60), width: 12, height: 24),
      Paint()..color = const Color(0xFFFFD27A),
    );
}

/// Crystal Cave: jagged rock walls, hanging stalactites and glowing crystal
/// clusters along the walls and floor, with a cool mist in the middle.
void paintCaveScene(Canvas canvas, Size size, Color glow) {
  final w = size.width;
  final h = size.height;
  final rng = SeededRng(3131);

  // Far crystals glinting in the dark, high up.
  for (var i = 0; i < 40; i++) {
    final c = Offset(
      140 + rng.nextDouble() * (w - 280),
      h * (0.04 + rng.nextDouble() * 0.25),
    );
    canvas.drawCircle(
      c,
      1.5 + rng.nextDouble() * 2.5,
      Paint()
        ..color = alpha(const Color(0xFFB8F2FF), 0.3 + rng.nextDouble() * 0.5),
    );
  }

  _mist(canvas, Rect.fromLTWH(0, h * 0.45, w, h * 0.3), glow, 0.18);

  // Rock walls: jagged edges stepping in and out down both sides.
  const rock = [Color(0xFF1E1638), Color(0xFF0C0818)];
  for (final left in [true, false]) {
    final wall = Path();
    final edge = left ? 0.0 : w;
    wall.moveTo(edge, -10);
    for (var y = -10.0; y <= h + 10; y += 120) {
      final depth = 150 + rng.nextDouble() * 90;
      wall.lineTo(left ? depth : w - depth, y);
    }
    wall
      ..lineTo(edge, h + 10)
      ..close();
    canvas
      ..drawPath(
        wall,
        Paint()
          ..shader = Gradient.linear(
            Offset(left ? 0 : w, 0),
            Offset(left ? 260 : w - 260, 0),
            rock,
          ),
      )
      ..drawPath(
        wall,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = alpha(glow, 0.35),
      );
  }

  // Stalactites along the ceiling.
  final drip = Paint()..color = const Color(0xFF17112C);
  for (var x = 60.0; x < w; x += 70 + rng.nextDouble() * 60) {
    final len = 60 + rng.nextDouble() * 150;
    final half = 16 + rng.nextDouble() * 16;
    canvas.drawPath(
      Path()
        ..moveTo(x - half, -4)
        ..lineTo(x + half, -4)
        ..lineTo(x + rng.nextDouble() * 6 - 3, len)
        ..close(),
      drip,
    );
  }

  // Cave floor.
  final floorTop = h - 190;
  canvas.drawPath(
    Path()
      ..moveTo(0, floorTop + 30)
      ..quadraticBezierTo(w * 0.3, floorTop - 20, w * 0.55, floorTop + 10)
      ..quadraticBezierTo(w * 0.8, floorTop + 35, w, floorTop)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close(),
    Paint()
      ..shader = Gradient.linear(Offset(0, floorTop), Offset(0, h), const [
        Color(0xFF221A40),
        Color(0xFF0A0716),
      ]),
  );

  // Glowing crystal clusters on the walls and the floor.
  const crystalColors = [
    Color(0xFF7BE0FF),
    Color(0xFFB57BFF),
    Color(0xFF7BFFC8),
  ];
  final clusters = [
    Offset(150, h * 0.22),
    Offset(w - 160, h * 0.3),
    Offset(130, h * 0.62),
    Offset(w - 140, h * 0.7),
    Offset(220, h - 150),
    Offset(w - 250, h - 140),
    Offset(w * 0.5, h - 120),
  ];
  for (var i = 0; i < clusters.length; i++) {
    _crystalCluster(
      canvas,
      clusters[i],
      crystalColors[i % crystalColors.length],
      rng,
      scale: i >= 4 ? 1.2 : 0.9,
    );
  }
}

void _crystalCluster(
  Canvas canvas,
  Offset base,
  Color color,
  SeededRng rng, {
  double scale = 1,
}) {
  canvas.drawCircle(
    base.translate(0, -40 * scale),
    110 * scale,
    Paint()
      ..color = alpha(color, 0.22)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40),
  );
  for (var k = 0; k < 4; k++) {
    final tilt = (k - 1.5) * 0.32 + (rng.nextDouble() - 0.5) * 0.2;
    final len = (70 + rng.nextDouble() * 70) * scale;
    final half = (13 + rng.nextDouble() * 8) * scale;
    canvas
      ..save()
      ..translate(base.dx + (k - 1.5) * 16 * scale, base.dy)
      ..rotate(tilt);
    final shard = Path()
      ..moveTo(-half, 0)
      ..lineTo(-half, -len * 0.75)
      ..lineTo(0, -len)
      ..lineTo(half, -len * 0.75)
      ..lineTo(half, 0)
      ..close();
    canvas
      ..drawPath(
        shard,
        Paint()
          ..shader = Gradient.linear(
            Offset(-half, 0),
            Offset(half, 0),
            [darken(color, 0.35), lighten(color, 0.35), color],
            const [0, 0.45, 1],
          ),
      )
      ..drawLine(
        Offset(0, -len),
        Offset.zero,
        Paint()
          ..strokeWidth = 2
          ..color = alpha(white, 0.55),
      )
      ..restore();
  }
}
