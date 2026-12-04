import 'dart:math' as math;
import 'dart:ui';

import 'package:tint_tangle/features/game/flame/look/jar_spec.dart';
import 'package:tint_tangle/features/game/flame/render/liquid_layer.dart';
import 'package:tint_tangle/features/game/flame/render/liquid_renderer.dart';

import '../art_kit.dart';

/// Glass seen from behind the liquid: faint tint and inner shadow.
void paintBottleBack(Canvas canvas, Size size, [JarSpec j = JarSpec.flask]) {
  final path = j.glass;
  final bounds = path.getBounds();

  canvas.drawPath(
    path,
    Paint()
      ..shader = Gradient.linear(
        Offset(bounds.left, 0),
        Offset(bounds.right, 0),
        [
          alpha(j.glassTint, 0.20),
          alpha(j.glassTint, 0.07),
          alpha(j.glassTint, 0.12),
          alpha(j.glassTint, 0.26),
        ],
        const [0, 0.35, 0.7, 1],
      ),
  );

  // Inner shadow: blurred stroke clipped to the glass.
  canvas
    ..save()
    ..clipPath(path)
    ..drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 30
        ..color = alpha(const Color(0xFF1A0833), 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    )
    ..restore();

  // Thick glass base seen as a darker ellipse under the liquid.
  final base = Rect.fromLTRB(
    j.bodyLeft + 8,
    j.bottom - 26,
    j.bodyRight - 8,
    j.bottom + 2,
  );
  canvas.drawOval(base, Paint()..color = alpha(const Color(0xFF3B1B6B), 0.35));
  if (j.sodaGlass) {
    // Heavy returnable-bottle base: a thick tinted slab of glass.
    canvas
      ..save()
      ..clipPath(path)
      ..drawRect(
        Rect.fromLTRB(j.bodyLeft, j.bottom - 44, j.bodyRight, j.bottom),
        Paint()
          ..shader = Gradient.linear(
            Offset(0, j.bottom - 44),
            Offset(0, j.bottom),
            [alpha(j.glassTint, 0.1), alpha(darken(j.glassTint, 0.4), 0.7)],
          ),
      )
      ..restore();
  }
}

final _liquid = <JarSpec, LiquidRenderer>{};

/// Liquid layers bottom to top, drawn by the same renderer the game uses.
void paintLiquidLayers(
  Canvas canvas,
  List<Color> layers, [
  JarSpec jar = JarSpec.flask,
]) {
  _liquid
      .putIfAbsent(jar, () => LiquidRenderer(jar))
      .paint(canvas, LiquidLayer.fromColors(layers));
}

/// Glass seen in front of the liquid: edges, streaks, rim. Highlights are
/// placed from the jar's own numbers, so every jar is lit the same way.
void paintBottleFront(Canvas canvas, Size size, [JarSpec j = JarSpec.flask]) {
  final path = j.glass;

  // Edge darkening and light falloff, clipped to the glass.
  canvas
    ..save()
    ..clipPath(path)
    ..drawPath(
      path,
      Paint()
        ..shader = Gradient.linear(
          Offset(j.bodyLeft, 0),
          Offset(j.bodyRight, 0),
          [
            alpha(const Color(0xFF12052B), 0.40),
            alpha(const Color(0xFF12052B), 0.0),
            alpha(const Color(0xFF12052B), 0.0),
            alpha(const Color(0xFF12052B), 0.34),
          ],
          const [0, 0.14, 0.82, 1],
        ),
    )
    ..restore();

  // Outline: bright inner line + darker outer line.
  canvas
    ..drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..shader = Gradient.linear(
          Offset(0, j.neckTop),
          Offset(0, j.bottom),
          [
            alpha(white, 0.85),
            alpha(const Color(0xFFCFD8FF), 0.55),
            alpha(const Color(0xFFCFD8FF), 0.40),
          ],
          const [0, 0.35, 1],
        ),
    )
    ..drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = alpha(const Color(0xFF12052B), 0.55),
    );

  // Long left specular streak.
  _streak(
    canvas,
    Rect.fromLTWH(
      j.bodyLeft + 22,
      j.shoulderEnd + 20,
      16,
      j.bottom - j.shoulderEnd - 66,
    ),
    0.70,
  );
  // Short right streak.
  _streak(
    canvas,
    Rect.fromLTWH(j.bodyRight - 34, j.shoulderEnd + 34, 9, 150),
    0.38,
  );
  // Dot highlights.
  canvas
    ..drawCircle(
      Offset(j.bodyLeft + 30, j.shoulderEnd),
      5,
      Paint()..color = alpha(white, 0.55),
    )
    ..drawCircle(
      Offset(j.bodyRight - 30, j.bottom - 52),
      4,
      Paint()..color = alpha(white, 0.30),
    );
  // Neck streak.
  _streak(
    canvas,
    Rect.fromLTWH(
      j.neckLeft + 10,
      j.neckTop + 18,
      7,
      j.shoulderStart - j.neckTop - 32,
    ),
    0.55,
  );

  // Curved glare across the shoulder.
  canvas.drawArc(
    Rect.fromLTWH(
      j.bodyLeft + 26,
      j.shoulderStart + 22,
      j.bodyRight - j.bodyLeft - 52,
      90,
    ),
    math.pi * 1.1,
    math.pi * 0.5,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = alpha(white, 0.32),
  );

  // Bottom base curve highlight.
  canvas.drawArc(
    Rect.fromLTRB(j.bodyLeft + 10, j.bottom - 34, j.bodyRight - 10, j.bottom),
    math.pi * 0.15,
    math.pi * 0.7,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = alpha(white, 0.38),
  );

  if (j.ribs > 0) _paintRibs(canvas, j);
  if (j.sodaGlass) _paintSodaDetails(canvas, j);
  _paintRim(canvas, j);
}

/// Ribs running up the shoulder towards the neck, a green edge to the
/// glass, and the bead under the lip that a crown cap clamps onto.
void _paintSodaDetails(Canvas canvas, JarSpec j) {
  final gap = (j.bodyRight - j.bodyLeft) / (j.ribs + 1);
  final neckGap = (j.neckRight - j.neckLeft) / (j.ribs + 1);
  final top = j.shoulderStart + 34;
  final bottom = j.shoulderEnd - 6;
  final light = Paint()
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round
    ..shader = Gradient.linear(Offset(0, top), Offset(0, bottom), [
      alpha(white, 0),
      alpha(white, 0.3),
    ]);
  final dark = Paint()
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round
    ..shader = Gradient.linear(Offset(0, top), Offset(0, bottom), [
      alpha(darken(j.glassTint, 0.6), 0),
      alpha(darken(j.glassTint, 0.6), 0.25),
    ]);
  canvas
    ..save()
    ..clipPath(j.glass);
  for (var i = 1; i <= j.ribs; i++) {
    final from = Offset(j.neckLeft + neckGap * i, top);
    final to = Offset(j.bodyLeft + gap * i, bottom);
    canvas
      ..drawLine(from, to, light)
      ..drawLine(from.translate(3, 0), to.translate(4, 0), dark);
  }
  canvas.restore();

  // Heel: the thick rounded glass at the base catches a band of light.
  final heel = Rect.fromLTRB(
    j.bodyLeft + 6,
    j.bottom - 40,
    j.bodyRight - 6,
    j.bottom - 4,
  );
  canvas
    ..drawArc(
      heel,
      math.pi * 0.08,
      math.pi * 0.84,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..color = alpha(lighten(j.glassTint, 0.6), 0.75),
    )
    ..drawArc(
      heel.deflate(8),
      math.pi * 0.15,
      math.pi * 0.7,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = alpha(darken(j.glassTint, 0.5), 0.6),
    );

  // Tinted glass edge, so the bottle reads green even when empty.
  canvas.drawPath(
    j.glass,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..color = alpha(j.glassTint, 0.55),
  );

  // Bead: a thick glass ring just under the lip.
  final cx = (j.neckLeft + j.neckRight) / 2;
  final bead = Rect.fromCenter(
    center: Offset(cx, j.neckTop + 22),
    width: j.neckRight - j.neckLeft + 12,
    height: 14,
  );
  canvas
    ..drawRRect(
      RRect.fromRectAndRadius(bead, const Radius.circular(7)),
      Paint()
        ..shader = Gradient.linear(
          bead.topLeft,
          bead.topRight,
          [
            alpha(darken(j.glassTint, 0.3), 0.8),
            alpha(white, 0.75),
            alpha(j.glassTint, 0.6),
            alpha(darken(j.glassTint, 0.3), 0.8),
          ],
          const [0, 0.3, 0.65, 1],
        ),
    )
    ..drawRRect(
      RRect.fromRectAndRadius(bead, const Radius.circular(7)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = alpha(const Color(0xFF12052B), 0.45),
    );
}

/// Moulded vertical ribs: a light and a dark line each, fading out at both
/// ends, clipped to the glass and kept faint so the liquid reads clearly.
void _paintRibs(Canvas canvas, JarSpec j) {
  final top = j.shoulderEnd + 24;
  final bottom = j.bottom - (j.sodaGlass ? 30 : 46);
  final gap = (j.bodyRight - j.bodyLeft) / (j.ribs + 1);
  Paint line(Color c, double peak) => Paint()
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round
    ..shader = Gradient.linear(
      Offset(0, top),
      Offset(0, bottom),
      [alpha(c, 0), alpha(c, peak), alpha(c, peak), alpha(c, 0)],
      const [0, 0.2, 0.8, 1],
    );
  final light = line(white, 0.28);
  final dark = line(darken(j.glassTint, 0.6), 0.22);
  canvas
    ..save()
    ..clipPath(j.glass);
  for (var i = 1; i <= j.ribs; i++) {
    final x = j.bodyLeft + gap * i;
    canvas
      ..drawLine(Offset(x, top), Offset(x, bottom), light)
      ..drawLine(Offset(x + 4, top), Offset(x + 4, bottom), dark);
  }
  canvas.restore();
}

void _streak(Canvas canvas, Rect rect, double peak) {
  final rr = RRect.fromRectAndRadius(rect, Radius.circular(rect.width / 2));
  canvas.drawRRect(
    rr,
    Paint()
      ..shader = Gradient.linear(
        rect.topCenter,
        rect.bottomCenter,
        [
          alpha(white, 0),
          alpha(white, peak),
          alpha(white, peak),
          alpha(white, 0),
        ],
        const [0, 0.25, 0.7, 1],
      ),
  );
}

void _paintRim(Canvas canvas, JarSpec j) {
  final cx = (j.neckLeft + j.neckRight) / 2;
  final rimW = j.neckRight - j.neckLeft + 18;
  final outer = Rect.fromCenter(
    center: Offset(cx, j.neckTop),
    width: rimW,
    height: 26,
  );
  final inner = outer.deflate(6);

  canvas
    ..drawOval(
      outer,
      Paint()
        ..shader = Gradient.linear(outer.topCenter, outer.bottomCenter, [
          alpha(white, 0.95),
          alpha(const Color(0xFFB9C8FF), 0.75),
        ]),
    )
    // Dark opening.
    ..drawOval(inner, Paint()..color = alpha(const Color(0xFF1A0833), 0.80))
    // Light catching inner back edge.
    ..drawArc(
      inner,
      math.pi,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = alpha(white, 0.35),
    )
    ..drawOval(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = alpha(const Color(0xFF12052B), 0.5),
    );
}

/// Full composed bottle (back, liquid, front) for previews and icons.
void paintBottleComposite(
  Canvas canvas,
  Size size,
  List<Color> layers, [
  JarSpec jar = JarSpec.flask,
]) {
  paintBottleBack(canvas, size, jar);
  paintLiquidLayers(canvas, layers, jar);
  paintBottleFront(canvas, size, jar);
}
