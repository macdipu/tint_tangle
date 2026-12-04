import 'dart:math' as math;
import 'dart:ui';

import 'package:tint_tangle/ui_kit/rewards/loader_flask_geometry.dart';

import '../art_kit.dart';

/// Art for the rewards kit (StreakFlame, GameLoader). Pseudo-3D glossy look,
/// light from the top-left like every other generated asset.

const kitFlameDesignSize = Size(128, 128);

Path _flameOuter() => Path()
  ..moveTo(64, 118)
  ..cubicTo(34, 118, 20, 96, 26, 72)
  ..cubicTo(31, 52, 46, 44, 48, 22)
  ..cubicTo(58, 32, 62, 44, 62, 54)
  ..cubicTo(70, 44, 78, 30, 76, 8)
  ..cubicTo(96, 28, 108, 52, 104, 78)
  ..cubicTo(101, 102, 88, 118, 64, 118)
  ..close();

Path _flameCore() => Path()
  ..moveTo(64, 113)
  ..cubicTo(47, 113, 40, 100, 43, 88)
  ..cubicTo(46, 76, 56, 70, 58, 58)
  ..cubicTo(65, 65, 69, 72, 70, 80)
  ..cubicTo(75, 74, 79, 66, 80, 57)
  ..cubicTo(90, 72, 90, 92, 85, 103)
  ..cubicTo(81, 110, 73, 113, 64, 113)
  ..close();

/// Streak flame: orange-red body, hot yellow core, glossy highlight.
void paintKitFlame(Canvas canvas, Size size) {
  final outer = _flameOuter();
  final core = _flameCore();
  canvas
    // Warm glow so the flame reads as a light source on the dark lab.
    ..drawCircle(
      const Offset(64, 76),
      50,
      Paint()
        ..shader = Gradient.radial(const Offset(64, 76), 50, [
          alpha(const Color(0xFFFF8A1F), 0.45),
          alpha(const Color(0xFFFF8A1F), 0),
        ]),
    )
    ..drawPath(
      outer.shift(const Offset(2, 5)),
      Paint()
        ..color = alpha(black, 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    )
    ..drawPath(
      outer,
      Paint()
        ..shader = Gradient.linear(
          const Offset(50, 10),
          const Offset(78, 118),
          const [Color(0xFFFFC23D), Color(0xFFFF6A1F), Color(0xFFD9261C)],
          const [0, 0.45, 1],
        ),
    )
    ..drawPath(
      core,
      Paint()
        ..shader = Gradient.radial(
          const Offset(62, 98),
          40,
          const [Color(0xFFFFFBE0), Color(0xFFFFE14D), Color(0xFFFFA22E)],
          const [0, 0.45, 1],
        ),
    )
    ..drawPath(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF7A1208),
    );
  // Glossy streak on the upper-left of the body.
  canvas
    ..save()
    ..translate(40, 74)
    ..rotate(-0.45)
    ..drawOval(
      Rect.fromCenter(center: Offset.zero, width: 9, height: 26),
      Paint()..color = alpha(white, 0.55),
    )
    ..restore()
    ..drawCircle(const Offset(72, 30), 3.5, Paint()..color = alpha(white, 0.6));
}

Path _flaskPath() {
  const g = LoaderFlaskGeometry.bulbCenter;
  const r = LoaderFlaskGeometry.bulbRadius;
  return Path.combine(
    PathOperation.union,
    Path()..addOval(Rect.fromCircle(center: g, radius: r)),
    Path()..addRRect(
      RRect.fromRectAndRadius(
        LoaderFlaskGeometry.neck,
        const Radius.circular(4),
      ),
    ),
  );
}

const _potionTop = Color(0xFF3DF2D2);
const _potionBottom = Color(0xFF0B7F94);

/// Back layer of the loader flask: shadow, back glass and the potion.
/// Bubbles are painted at runtime between this and the front layer.
void paintKitLoaderFlaskBack(Canvas canvas, Size size) {
  const c = LoaderFlaskGeometry.bulbCenter;
  const r = LoaderFlaskGeometry.bulbRadius;
  const top = LoaderFlaskGeometry.liquidTop;
  final flask = _flaskPath();
  canvas
    ..drawOval(
      Rect.fromCenter(center: const Offset(84, 190), width: 110, height: 16),
      Paint()
        ..color = alpha(black, 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    )
    ..drawPath(
      flask,
      Paint()
        ..shader = Gradient.linear(
          const Offset(40, 40),
          const Offset(130, 190),
          [
            alpha(const Color(0xFFD9C8FF), 0.28),
            alpha(const Color(0xFF3A1766), 0.5),
          ],
        ),
    );
  const inner = r - LoaderFlaskGeometry.wall;
  canvas
    ..save()
    ..clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: inner)))
    ..drawRect(
      Rect.fromLTRB(c.dx - r, top, c.dx + r, c.dy + r),
      Paint()
        ..shader = Gradient.linear(
          const Offset(0, top),
          Offset(0, c.dy + inner),
          const [_potionTop, _potionBottom],
        ),
    )
    // Light passing through the potion from the top-left.
    ..drawCircle(
      c + const Offset(-14, 6),
      34,
      Paint()
        ..shader = Gradient.radial(c + const Offset(-14, 6), 34, [
          alpha(white, 0.35),
          alpha(white, 0),
        ]),
    );
  final dy = top - c.dy;
  final half = math.sqrt(inner * inner - dy * dy);
  canvas
    ..drawOval(
      Rect.fromCenter(center: Offset(c.dx, top), width: half * 2, height: 10),
      Paint()..color = lighten(_potionTop, 0.35),
    )
    ..restore();
}

/// Front layer: glass outline, lip and highlights over the bubbles.
void paintKitLoaderFlaskFront(Canvas canvas, Size size) {
  const c = LoaderFlaskGeometry.bulbCenter;
  const r = LoaderFlaskGeometry.bulbRadius;
  final flask = _flaskPath();
  final lip = RRect.fromRectAndRadius(
    LoaderFlaskGeometry.lip,
    const Radius.circular(6),
  );
  canvas
    ..drawPath(
      flask,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = alpha(const Color(0xFFEDE4FF), 0.75),
    )
    ..drawPath(
      flask,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = alpha(const Color(0xFF1E0838), 0.6),
    )
    ..drawRRect(
      lip,
      Paint()
        ..shader = Gradient.linear(
          LoaderFlaskGeometry.lip.topLeft,
          LoaderFlaskGeometry.lip.bottomRight,
          [alpha(white, 0.85), alpha(const Color(0xFFB9A6FF), 0.7)],
        ),
    )
    ..drawRRect(
      lip,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = alpha(const Color(0xFF1E0838), 0.6),
    )
    // Top-left gloss arc on the bulb.
    ..drawArc(
      Rect.fromCircle(center: c, radius: r - 10),
      math.pi * 1.02,
      math.pi * 0.42,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..color = alpha(white, 0.6),
    )
    // Faint bounce light on the lower right.
    ..drawArc(
      Rect.fromCircle(center: c, radius: r - 8),
      math.pi * 0.08,
      math.pi * 0.35,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = alpha(white, 0.22),
    )
    ..drawRRect(
      RRect.fromLTRBR(69, 38, 74, 84, const Radius.circular(3)),
      Paint()..color = alpha(white, 0.5),
    )
    ..drawCircle(
      c + const Offset(-30, -26),
      4,
      Paint()..color = alpha(white, 0.8),
    );
}
