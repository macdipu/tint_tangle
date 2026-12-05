import 'dart:math' as math;
import 'dart:ui';

import 'package:tint_engine/tint_engine.dart';

import '../art_kit.dart';

/// The free lab look as a room with depth: a deep arched window onto the
/// night sky (moon and stars live there), a stone back wall, moonlight
/// shafts, out-of-focus potion shelves at both edges and a workbench in
/// perspective. The middle band stays calm so the bottles read clearly.
void paintLabScene(
  Canvas canvas,
  Size size, {
  required Color glow,
  required List<Color> bokeh,
}) {
  final w = size.width;
  final h = size.height;
  final rng = SeededRng(2026);

  _stoneWall(canvas, w, h, rng);
  _calmMiddle(canvas, w, h, glow);
  _window(canvas, w, h, rng);
  _lightShafts(canvas, w, h);
  _shelves(canvas, w, h, rng);
  _workbench(canvas, w, h);
  _foregroundBokeh(canvas, w, h, rng, bokeh);
  _dust(canvas, w, h, rng);
}

/// Faint stone blocks, lit by the glow in the middle and lost in shadow at
/// the edges. Each block has a lit top edge and a dark bottom edge, so the
/// wall has relief without pulling the eye.
void _stoneWall(Canvas canvas, double w, double h, SeededRng rng) {
  const rowH = 86.0;
  final light = Paint()
    ..strokeWidth = 2
    ..color = alpha(const Color(0xFFD9B8FF), 0.05);
  final dark = Paint()
    ..strokeWidth = 3
    ..color = alpha(const Color(0xFF0A0318), 0.22);
  var row = 0;
  for (var y = 0.0; y < h * 0.84; y += rowH, row++) {
    final offset = row.isEven ? 0.0 : -90.0;
    for (var x = offset; x < w; x += 180) {
      final bw = 180 - rng.nextDouble() * 6;
      final r = Rect.fromLTWH(x + 3, y + 3, bw - 6, rowH - 6);
      // Each block a touch lighter or darker, for a hand-cut look.
      canvas
        ..drawRect(
          r,
          Paint()
            ..color = alpha(
              rng.nextDouble() < 0.5 ? white : black,
              0.015 + rng.nextDouble() * 0.03,
            ),
        )
        ..drawLine(r.topLeft, r.topRight, light)
        ..drawLine(r.bottomLeft, r.bottomRight, dark)
        ..drawLine(r.topRight, r.bottomRight, dark);
    }
  }
}

/// Arched window with a deep stone reveal: the inner walls of the opening
/// recede towards the glass, which is what makes it read as a hole in a
/// thick wall rather than a picture on it.
void _window(Canvas canvas, double w, double h, SeededRng rng) {
  final cx = w / 2;
  const outerW = 480.0;
  const innerW = 380.0;
  final top = h * 0.045;
  final bottom = h * 0.30;
  const depth = 34.0;

  Path arch(double width, double topY, double bottomY) {
    final l = cx - width / 2;
    final r = cx + width / 2;
    final spring = topY + width / 2;
    return Path()
      ..moveTo(l, bottomY)
      ..lineTo(l, spring)
      ..arcToPoint(Offset(r, spring), radius: Radius.circular(width / 2))
      ..lineTo(r, bottomY)
      ..close();
  }

  final outer = arch(outerW, top, bottom);
  final inner = arch(innerW, top + depth, bottom - depth * 0.6);

  // Moonlight spilling onto the wall around the opening.
  canvas.drawPath(
    outer,
    Paint()
      ..color = alpha(const Color(0xFFB9A8FF), 0.22)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 70),
  );

  // Reveal: the thick wall seen at an angle, lit on the right (the light
  // comes in from outside, top left), shaded on the left.
  canvas
    ..drawPath(
      outer,
      Paint()
        ..shader = Gradient.linear(
          Offset(cx - outerW / 2, 0),
          Offset(cx + outerW / 2, 0),
          const [Color(0xFF1C0C33), Color(0xFF2A1748), Color(0xFF4A3470)],
          const [0, 0.5, 1],
        ),
    )
    ..drawPath(
      outer,
      Paint()
        ..shader = Gradient.linear(Offset(0, top), Offset(0, bottom), [
          alpha(black, 0),
          alpha(black, 0.35),
        ]),
    );

  // Night sky through the glass.
  final skyTop = top + depth;
  final skyBottom = bottom - depth * 0.6;
  canvas
    ..save()
    ..clipPath(inner)
    ..drawRect(
      Rect.fromLTRB(cx - innerW, skyTop, cx + innerW, skyBottom),
      Paint()
        ..shader = Gradient.linear(
          Offset(0, skyTop),
          Offset(0, skyBottom),
          const [Color(0xFF120A3A), Color(0xFF2E1B66), Color(0xFF4A2A86)],
          const [0, 0.6, 1],
        ),
    );
  for (var i = 0; i < 40; i++) {
    canvas.drawCircle(
      Offset(
        cx - innerW / 2 + rng.nextDouble() * innerW,
        skyTop + rng.nextDouble() * (skyBottom - skyTop),
      ),
      0.8 + rng.nextDouble() * 1.6,
      Paint()..color = alpha(white, 0.3 + rng.nextDouble() * 0.6),
    );
  }
  _crescentMoon(canvas, Offset(cx - 70, skyTop + 120));
  // Faint reflection on the glass: a diagonal sheen.
  canvas
    ..drawPath(
      Path()
        ..moveTo(cx - innerW / 2, skyTop + 200)
        ..lineTo(cx - innerW / 2 + 140, skyTop)
        ..lineTo(cx - innerW / 2 + 210, skyTop)
        ..lineTo(cx - innerW / 2, skyTop + 300)
        ..close(),
      Paint()..color = alpha(white, 0.05),
    )
    ..restore();

  // Mullions: bevelled iron bars, lit on the left edge.
  final cross = (skyTop + innerW / 2 + skyBottom) / 2;
  void bar(Offset a, Offset b) {
    canvas
      ..drawLine(
        a,
        b,
        Paint()
          ..strokeWidth = 12
          ..color = const Color(0xFF1A0E2C),
      )
      ..drawLine(
        a.translate(-3, -1),
        b.translate(-3, -1),
        Paint()
          ..strokeWidth = 2
          ..color = alpha(const Color(0xFFB9A8FF), 0.35),
      );
  }

  canvas
    ..save()
    ..clipPath(inner);
  bar(Offset(cx, skyTop), Offset(cx, skyBottom));
  bar(Offset(cx - innerW / 2, cross), Offset(cx + innerW / 2, cross));
  canvas
    ..restore()
    // Inner edge of the reveal, where wall meets glass.
    ..drawPath(
      inner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = alpha(const Color(0xFF0A0318), 0.7),
    )
    // Outer edge catches the room's glow.
    ..drawPath(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = alpha(const Color(0xFFD9B8FF), 0.22),
    );

  // Stone sill with a lit top face and a shadowed front face.
  final sill = Rect.fromLTRB(
    cx - outerW / 2 - 30,
    bottom,
    cx + outerW / 2 + 30,
    bottom + 16,
  );
  canvas
    ..drawRect(
      sill.shift(const Offset(0, 16)),
      Paint()
        ..color = alpha(black, 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    )
    ..drawRect(
      sill,
      Paint()
        ..shader = Gradient.linear(sill.topCenter, sill.bottomCenter, const [
          Color(0xFF6E5A94),
          Color(0xFF3A2A58),
        ]),
    )
    ..drawRect(
      Rect.fromLTRB(sill.left, sill.bottom, sill.right, sill.bottom + 14),
      Paint()..color = const Color(0xFF22143A),
    );
}

void _crescentMoon(Canvas canvas, Offset c) {
  canvas.drawCircle(
    c,
    100,
    Paint()
      ..color = alpha(const Color(0xFFFFE9A8), 0.16)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 36),
  );
  final crescent = Path.combine(
    PathOperation.difference,
    Path()..addOval(Rect.fromCircle(center: c, radius: 54)),
    Path()
      ..addOval(Rect.fromCircle(center: c + const Offset(26, -14), radius: 47)),
  );
  canvas
    ..drawPath(
      crescent,
      Paint()
        ..shader = Gradient.linear(
          c + const Offset(-54, -54),
          c + const Offset(34, 54),
          const [Color(0xFFFFF4CC), Color(0xFFE9C46A)],
        ),
    )
    ..drawPath(
      crescent,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = alpha(white, 0.5),
    );
}

/// Soft beams from the window falling towards the bench: they widen with
/// distance and fade, which gives the air in the room volume.
void _lightShafts(Canvas canvas, double w, double h) {
  final cx = w / 2;
  final from = h * 0.14;
  final to = h * 0.86;
  for (final (dx, spread, a) in const [
    (-110.0, 160.0, 0.07),
    (10.0, 120.0, 0.05),
    (120.0, 170.0, 0.06),
  ]) {
    final beam = Path()
      ..moveTo(cx + dx - 40, from)
      ..lineTo(cx + dx + 40, from)
      ..lineTo(cx + dx + 160 + spread, to)
      ..lineTo(cx + dx + 160 - spread, to)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = Gradient.linear(Offset(0, from), Offset(0, to), [
          alpha(const Color(0xFFC9B8FF), a),
          alpha(const Color(0xFFC9B8FF), 0),
        ])
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
  }
}

const _potionColors = [
  Color(0xFFFF5C8A),
  Color(0xFF5CE1FF),
  Color(0xFF7CFF8A),
  Color(0xFFFFC85C),
  Color(0xFFB57BFF),
];

/// Shelves of potions on both side walls, close to the viewer, so they
/// sit out of focus (blurred) and darker. Each jar still has a glowing
/// liquid and a glint, so the edges of the room feel alive.
void _shelves(Canvas canvas, double w, double h, SeededRng rng) {
  for (final left in [true, false]) {
    final x0 = left ? -30.0 : w - 170;
    canvas.saveLayer(
      Rect.fromLTWH(x0 - 40, 0, 240, h),
      Paint()..imageFilter = ImageFilter.blur(sigmaX: 2.5, sigmaY: 2.5),
    );
    for (var s = 0; s < 4; s++) {
      final y = h * (0.2 + s * 0.17);
      // Plank: top face, front face, and the shadow it throws on the wall.
      final plank = Rect.fromLTWH(x0, y, 200, 14);
      canvas
        ..drawRect(
          plank.shift(const Offset(0, 22)),
          Paint()
            ..color = alpha(black, 0.4)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
        )
        ..drawRect(
          plank,
          Paint()
            ..shader = Gradient.linear(
              plank.topCenter,
              plank.bottomCenter,
              const [Color(0xFF6B4A3A), Color(0xFF4A2E22)],
            ),
        )
        ..drawRect(
          Rect.fromLTWH(x0, y + 14, 200, 12),
          Paint()..color = const Color(0xFF2A1810),
        );
      var x = x0 + 30;
      while (x < x0 + 180) {
        final jw = 26 + rng.nextDouble() * 22;
        final jh = 44 + rng.nextDouble() * 50;
        _shelfJar(
          canvas,
          Rect.fromLTWH(x, y - jh, jw, jh),
          _potionColors[rng.nextInt(_potionColors.length)],
          rng.nextDouble(),
        );
        x += jw + 10 + rng.nextDouble() * 14;
      }
    }
    canvas.restore();

    // Side walls fall into shadow, the closer the darker.
    final edge = left ? 0.0 : w;
    final inward = left ? 260.0 : w - 260;
    canvas.drawRect(
      Rect.fromLTRB(math.min(edge, inward), 0, math.max(edge, inward), h),
      Paint()
        ..shader = Gradient.linear(Offset(edge, 0), Offset(inward, 0), [
          alpha(const Color(0xFF07020F), 0.55),
          alpha(const Color(0xFF07020F), 0),
        ]),
    );
  }
}

void _shelfJar(Canvas canvas, Rect r, Color liquid, double fill) {
  final neckW = r.width * 0.42;
  final glass = RRect.fromLTRBAndCorners(
    r.left,
    r.top + r.height * 0.22,
    r.right,
    r.bottom,
    topLeft: Radius.circular(r.width * 0.4),
    topRight: Radius.circular(r.width * 0.4),
    bottomLeft: const Radius.circular(6),
    bottomRight: const Radius.circular(6),
  );
  final neck = Rect.fromLTWH(
    r.center.dx - neckW / 2,
    r.top,
    neckW,
    r.height * 0.3,
  );
  final level = glass.top + glass.height * (0.25 + fill * 0.4);
  canvas
    // Glow of the potion on the wall behind.
    ..drawCircle(
      Offset(r.center.dx, level + 10),
      r.width,
      Paint()
        ..color = alpha(liquid, 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
    )
    ..drawRect(neck, Paint()..color = alpha(const Color(0xFF9F8FD0), 0.35))
    ..drawRRect(glass, Paint()..color = alpha(const Color(0xFF9F8FD0), 0.22))
    ..save()
    ..clipRRect(glass)
    ..drawRect(
      Rect.fromLTRB(r.left, level, r.right, r.bottom),
      Paint()
        ..shader = Gradient.linear(
          Offset(r.left, 0),
          Offset(r.right, 0),
          [darken(liquid, 0.45), liquid, darken(liquid, 0.55)],
          const [0, 0.35, 1],
        ),
    )
    ..restore()
    ..drawRect(
      Rect.fromLTWH(
        r.left + r.width * 0.18,
        glass.top + 6,
        3,
        glass.height - 14,
      ),
      Paint()..color = alpha(white, 0.4),
    )
    // Cork.
    ..drawRect(
      Rect.fromLTWH(neck.left - 2, r.top - 8, neck.width + 4, 10),
      Paint()..color = const Color(0xFF8A5E32),
    );
}

/// A wooden workbench in perspective along the bottom: planks run towards
/// a vanishing point in the room, and the near edge has a lit top corner
/// and a dark front face.
void _workbench(Canvas canvas, double w, double h) {
  final top = h * 0.84;
  final front = h * 0.93;
  final vanish = Offset(w / 2, h * 0.45);

  final surface = Rect.fromLTRB(0, top, w, front);
  canvas
    // Shadow the bench throws up the wall.
    ..drawRect(
      Rect.fromLTRB(0, top - 50, w, top),
      Paint()
        ..shader = Gradient.linear(Offset(0, top - 50), Offset(0, top), [
          alpha(black, 0),
          alpha(black, 0.35),
        ]),
    )
    ..drawRect(
      surface,
      Paint()
        ..shader = Gradient.linear(
          surface.topCenter,
          surface.bottomCenter,
          const [Color(0xFF2E1A2A), Color(0xFF5A3A3E)],
        ),
    )
    // Glow of the room pooling on the bench top.
    ..drawOval(
      Rect.fromCenter(
        center: Offset(w / 2, (top + front) / 2),
        width: w * 0.8,
        height: front - top,
      ),
      Paint()
        ..color = alpha(const Color(0xFFB57BFF), 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30),
    );

  // Plank seams converge on the vanishing point.
  final seam = Paint()
    ..strokeWidth = 2.5
    ..color = alpha(const Color(0xFF120812), 0.55);
  for (var x = -w; x <= w * 2; x += 150) {
    final t = (top - vanish.dy) / (front - vanish.dy);
    final atTop = Offset(vanish.dx + (x - vanish.dx) * t, top);
    canvas.drawLine(atTop, Offset(x, front), seam);
  }

  // Front edge: lit corner line, then the dark face of the bench.
  canvas
    ..drawLine(
      Offset(0, front),
      Offset(w, front),
      Paint()
        ..strokeWidth = 4
        ..color = alpha(const Color(0xFFE6C7FF), 0.35),
    )
    ..drawRect(
      Rect.fromLTRB(0, front + 2, w, h),
      Paint()
        ..shader = Gradient.linear(Offset(0, front), Offset(0, h), const [
          Color(0xFF2A1420),
          Color(0xFF0E060E),
        ]),
    );
}

/// A few big, very soft discs in front of everything: out-of-focus sparks
/// near the lens, which pushes the room back.
void _foregroundBokeh(
  Canvas canvas,
  double w,
  double h,
  SeededRng rng,
  List<Color> colors,
) {
  for (var i = 0; i < 9; i++) {
    // Keep them to the edges: the middle belongs to the bottles.
    final side = i.isEven
        ? rng.nextDouble() * w * 0.22
        : w * (0.78 + rng.nextDouble() * 0.22);
    final c = Offset(side, h * (0.1 + rng.nextDouble() * 0.8));
    final r = 40 + rng.nextDouble() * 70;
    final color = colors[rng.nextInt(colors.length)];
    canvas
      ..drawCircle(
        c,
        r,
        Paint()
          ..color = alpha(color, 0.05 + rng.nextDouble() * 0.04)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      )
      ..drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = alpha(color, 0.06),
      );
  }
}

/// Dust drifting in the moonlight, brighter inside the shafts.
void _dust(Canvas canvas, double w, double h, SeededRng rng) {
  for (var i = 0; i < 70; i++) {
    final c = Offset(
      w * (0.2 + rng.nextDouble() * 0.6),
      h * (0.15 + rng.nextDouble() * 0.68),
    );
    canvas.drawCircle(
      c,
      1 + rng.nextDouble() * 2,
      Paint()
        ..color = alpha(const Color(0xFFE6DAFF), 0.12 + rng.nextDouble() * 0.3),
    );
  }
}

/// A soft haze of the room's glow over the middle of the wall, so the
/// stone fades out where the bottles stand.
void _calmMiddle(Canvas canvas, double w, double h, Color glow) {
  canvas.drawRect(
    Rect.fromLTWH(0, 0, w, h),
    Paint()
      ..shader = Gradient.radial(Offset(w / 2, h * 0.58), w * 0.62, [
        alpha(darken(glow, 0.35), 0.5),
        alpha(darken(glow, 0.35), 0),
      ]),
  );
}
