import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:tint_tangle/core/constants/palette.dart';
import 'package:tint_tangle/features/game/flame/render/bottle_geometry.dart';

import '../art_kit.dart';

const iconDesignSize = Size(128, 128);

/// One drawable piece of a glyph.
class _Shape {
  const _Shape.fill(this.path) : strokeWidth = null;
  const _Shape.stroke(this.path, this.strokeWidth);

  final Path path;
  final double? strokeWidth;
}

/// White glyph with a soft shadow so it reads on any colored button.
void Function(Canvas, Size) _glyph(List<_Shape> Function() build) {
  return (canvas, size) {
    final shapes = build();
    for (final pass in [0, 1]) {
      final shadow = pass == 0;
      for (final s in shapes) {
        final paint = Paint()
          ..color = shadow ? alpha(black, 0.35) : white
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        if (shadow)
          paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
        if (s.strokeWidth != null) {
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = s.strokeWidth!;
        }
        canvas.drawPath(
          shadow ? s.path.shift(const Offset(0, 4)) : s.path,
          paint,
        );
      }
    }
  };
}

Path _arrowHead(Offset tip, double angle, double size) {
  Offset p(double a, double len) =>
      tip + Offset(math.cos(angle + a) * len, math.sin(angle + a) * len);
  return Path()
    ..moveTo(tip.dx, tip.dy)
    ..lineTo(p(math.pi * 0.82, size).dx, p(math.pi * 0.82, size).dy)
    ..lineTo(p(-math.pi * 0.82, size).dx, p(-math.pi * 0.82, size).dy)
    ..close();
}

Path _star(Offset c, double outer, double inner, {int points = 5}) {
  final path = Path();
  for (var i = 0; i < points * 2; i++) {
    final r = i.isEven ? outer : inner;
    final a = -math.pi / 2 + i * math.pi / points;
    final p = Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r);
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  return path..close();
}

final iconPainters = <String, void Function(Canvas, Size)>{
  'icon_play': _glyph(
    () => [
      _Shape.fill(
        Path()
          ..moveTo(46, 30)
          ..lineTo(98, 64)
          ..lineTo(46, 98)
          ..close(),
      ),
    ],
  ),
  'icon_undo': _glyph(() {
    // Arc runs clockwise from the upper left; the arrow head sits at its start.
    const c = Offset(64, 68);
    const r = 32.0;
    const start = -2.45;
    final arc = Path()
      ..addArc(Rect.fromCircle(center: c, radius: r), start, 4.3);
    final from = c + Offset(math.cos(start) * r, math.sin(start) * r);
    // Reverse tangent of clockwise travel points away from the arc.
    final dir = math.atan2(-math.cos(start), math.sin(start));
    return [
      _Shape.stroke(arc, 13),
      _Shape.fill(
        _arrowHead(
          from + Offset(math.cos(dir) * 6, math.sin(dir) * 6),
          dir,
          28,
        ),
      ),
    ];
  }),
  'icon_restart': _glyph(() {
    const c = Offset(64, 64);
    const r = 32.0;
    final arc = Path()
      ..addArc(
        Rect.fromCircle(center: c, radius: r),
        -math.pi * 0.2,
        math.pi * 1.6,
      );
    final tip =
        c + Offset(math.cos(-math.pi * 0.2) * r, math.sin(-math.pi * 0.2) * r);
    return [
      _Shape.stroke(arc, 13),
      _Shape.fill(_arrowHead(tip + const Offset(4, 6), math.pi * 0.5, 28)),
    ];
  }),
  'icon_hint': _glyph(() {
    final bulb = Path()
      ..addOval(Rect.fromCircle(center: const Offset(64, 54), radius: 28));
    final neck = Path()
      ..addRRect(RRect.fromLTRBR(48, 80, 80, 92, const Radius.circular(5)));
    final base = Path()
      ..addRRect(RRect.fromLTRBR(52, 95, 76, 106, const Radius.circular(5)));
    Path ray(double a) {
      const c = Offset(64, 54);
      final p1 = c + Offset(math.cos(a) * 40, math.sin(a) * 40);
      final p2 = c + Offset(math.cos(a) * 50, math.sin(a) * 50);
      return Path()
        ..moveTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy);
    }

    return [
      _Shape.fill(bulb),
      _Shape.fill(neck),
      _Shape.fill(base),
      for (final a in [-2.3, -1.57, -0.84, 0.0, math.pi])
        _Shape.stroke(ray(a), 6),
    ];
  }),
  'icon_add_bottle': _glyph(() {
    // Small bottle outline from the real glass geometry.
    const k = 0.17;
    // Column-major 4x4: uniform scale k, then translate (18, 10).
    final m = Float64List.fromList([
      k,
      0,
      0,
      0,
      0,
      k,
      0,
      0,
      0,
      0,
      1,
      0,
      18,
      10,
      0,
      1,
    ]);
    final bottle = BottleGeometry.glassPath().transform(m);
    final plus = Path()
      ..addRRect(RRect.fromLTRBR(80, 88, 112, 98, const Radius.circular(4)))
      ..addRRect(RRect.fromLTRBR(91, 77, 101, 109, const Radius.circular(4)));
    return [_Shape.stroke(bottle, 7), _Shape.fill(plus)];
  }),
  'icon_settings': _glyph(() {
    const c = Offset(64, 64);
    final gear = Path();
    const teeth = 8;
    for (var i = 0; i < teeth; i++) {
      final a = i * 2 * math.pi / teeth;
      Offset p(double da, double r) =>
          c + Offset(math.cos(a + da) * r, math.sin(a + da) * r);
      final pts = [p(-0.20, 38), p(-0.14, 50), p(0.14, 50), p(0.20, 38)];
      if (i == 0) {
        gear.moveTo(pts[0].dx, pts[0].dy);
      } else {
        gear.lineTo(pts[0].dx, pts[0].dy);
      }
      for (var k = 1; k < pts.length; k++) {
        gear.lineTo(pts[k].dx, pts[k].dy);
      }
    }
    gear.close();
    final hole = Path()..addOval(Rect.fromCircle(center: c, radius: 17));
    return [_Shape.fill(Path.combine(PathOperation.difference, gear, hole))];
  }),
};

/// Gold coin with rim, embossed star and highlight.
void paintCoin(Canvas canvas, Size size) {
  const c = Offset(64, 64);
  canvas
    ..drawCircle(
      c + const Offset(0, 5),
      54,
      Paint()
        ..color = alpha(black, 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    )
    ..drawCircle(c, 54, Paint()..color = TintPalette.goldDark)
    ..drawCircle(
      c,
      52,
      Paint()
        ..shader = Gradient.linear(
          const Offset(20, 10),
          const Offset(110, 120),
          [const Color(0xFFFFF0A8), TintPalette.gold, TintPalette.goldDark],
          const [0, 0.5, 1],
        ),
    )
    ..drawCircle(
      c,
      40,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = alpha(TintPalette.goldDark, 0.65),
    )
    ..drawPath(
      _star(c, 24, 11),
      Paint()..color = alpha(TintPalette.goldDark, 0.75),
    )
    ..drawPath(
      _star(c + const Offset(-1.5, -2), 24, 11),
      Paint()
        ..shader = Gradient.linear(const Offset(40, 40), const Offset(88, 88), [
          const Color(0xFFFFF7CC),
          const Color(0xFFFFD25A),
        ]),
    )
    ..drawArc(
      Rect.fromCircle(center: c, radius: 46),
      math.pi * 1.05,
      math.pi * 0.45,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = alpha(white, 0.7),
    );
}

/// Earned star.
void paintStarFilled(Canvas canvas, Size size) {
  const c = Offset(64, 68);
  final star = _star(c, 54, 26);
  canvas
    ..drawPath(
      star.shift(const Offset(0, 6)),
      Paint()
        ..color = alpha(black, 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    )
    ..drawPath(
      star,
      Paint()
        ..shader = Gradient.linear(
          const Offset(30, 10),
          const Offset(100, 120),
          [const Color(0xFFFFF0A8), TintPalette.gold, TintPalette.goldDark],
          const [0, 0.5, 1],
        ),
    )
    ..drawPath(
      star,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFFB8680A),
    )
    ..drawPath(
      _star(c + const Offset(-3, -4), 30, 13),
      Paint()..color = alpha(white, 0.28),
    );
}

/// Unearned star slot.
void paintStarEmpty(Canvas canvas, Size size) {
  const c = Offset(64, 68);
  final star = _star(c, 54, 26);
  canvas
    ..drawPath(star, Paint()..color = alpha(const Color(0xFF1A0833), 0.55))
    ..drawPath(
      star,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeJoin = StrokeJoin.round
        ..color = alpha(const Color(0xFFB9A0E8), 0.55),
    );
}
