import 'dart:math' as math;
import 'dart:ui';

import 'package:tint_tangle/features/game/flame/render/bottle_geometry.dart';

import '../art_kit.dart';

typedef G = BottleGeometry;

/// Glass seen from behind the liquid: faint tint and inner shadow.
void paintBottleBack(Canvas canvas, Size size) {
  final path = G.glassPath();
  final bounds = path.getBounds();

  canvas.drawPath(
    path,
    Paint()
      ..shader = Gradient.linear(
        Offset(bounds.left, 0),
        Offset(bounds.right, 0),
        [
          alpha(const Color(0xFFB9C8FF), 0.20),
          alpha(const Color(0xFFB9C8FF), 0.07),
          alpha(const Color(0xFFB9C8FF), 0.12),
          alpha(const Color(0xFFB9C8FF), 0.26),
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
  const base = Rect.fromLTRB(
    G.bodyLeft + 8,
    G.bottom - 26,
    G.bodyRight - 8,
    G.bottom + 2,
  );
  canvas.drawOval(base, Paint()..color = alpha(const Color(0xFF3B1B6B), 0.35));
}

/// Liquid layers bottom to top, with cylinder shading and 3D surfaces.
///
/// Used by previews and the app icon. The game renders its own animated
/// liquid with the same geometry.
void paintLiquidLayers(Canvas canvas, List<Color> layers) {
  if (layers.isEmpty) return;
  final clip = G.glassPath();
  canvas
    ..save()
    ..clipPath(clip);

  const rx = (G.liquidRight - G.liquidLeft) / 2;
  const cx = (G.liquidLeft + G.liquidRight) / 2;

  for (var i = 0; i < layers.length; i++) {
    final c = layers[i];
    final yBottom = G.liquidBottom - i * G.layerHeight;
    final yTop = yBottom - G.layerHeight;
    final isTop = i == layers.length - 1;

    final shape = Path()
      ..addRect(Rect.fromLTRB(G.liquidLeft, yTop, G.liquidRight, yBottom))
      ..addOval(
        Rect.fromCenter(
          center: Offset(cx, yBottom),
          width: rx * 2,
          height: G.surfaceRadiusY * 2,
        ),
      );

    // Cylinder shading: dark edges, bright core.
    canvas.drawPath(
      shape,
      Paint()
        ..shader = Gradient.linear(
          const Offset(G.liquidLeft, 0),
          const Offset(G.liquidRight, 0),
          [darken(c, 0.38), c, lighten(c, 0.22), c, darken(c, 0.42)],
          const [0, 0.16, 0.45, 0.8, 1],
        ),
    );

    // Slight vertical depth.
    canvas.drawPath(
      shape,
      Paint()
        ..shader = Gradient.linear(
          Offset(0, yTop),
          Offset(0, yBottom + G.surfaceRadiusY),
          [alpha(white, 0.10), alpha(black, 0.0), alpha(black, 0.18)],
          const [0, 0.5, 1],
        ),
    );

    // Soft light line where this layer meets the next one up.
    if (!isTop) {
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(cx, yTop),
          width: rx * 2,
          height: G.surfaceRadiusY * 2,
        ),
        0,
        math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = alpha(white, 0.18),
      );
    }

    if (isTop) {
      final surface = Rect.fromCenter(
        center: Offset(cx, yTop),
        width: rx * 2,
        height: G.surfaceRadiusY * 2,
      );
      canvas
        ..drawOval(
          surface,
          Paint()
            ..shader = Gradient.radial(Offset(cx - 30, yTop - 2), rx, [
              lighten(c, 0.55),
              lighten(c, 0.15),
            ]),
        )
        ..drawOval(
          surface,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = alpha(white, 0.45),
        );
    }
  }
  canvas.restore();
}

/// Glass seen in front of the liquid: edges, streaks, rim.
void paintBottleFront(Canvas canvas, Size size) {
  final path = G.glassPath();

  // Edge darkening and light falloff, clipped to the glass.
  canvas
    ..save()
    ..clipPath(path)
    ..drawPath(
      path,
      Paint()
        ..shader = Gradient.linear(
          const Offset(G.bodyLeft, 0),
          const Offset(G.bodyRight, 0),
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
          const Offset(0, G.neckTop),
          const Offset(0, G.bottom),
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
  _streak(canvas, const Rect.fromLTWH(46, 256, 16, 310), 0.70);
  // Short right streak.
  _streak(canvas, const Rect.fromLTWH(198, 270, 9, 150), 0.38);
  // Dot highlights.
  canvas
    ..drawCircle(const Offset(54, 236), 5, Paint()..color = alpha(white, 0.55))
    ..drawCircle(
      const Offset(202, 560),
      4,
      Paint()..color = alpha(white, 0.30),
    );
  // Neck streak.
  _streak(canvas, const Rect.fromLTWH(94, 62, 7, 74), 0.55);

  // Curved glare across the shoulder.
  canvas.drawArc(
    const Rect.fromLTWH(50, 172, 156, 90),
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
    const Rect.fromLTRB(
      G.bodyLeft + 10,
      G.bottom - 34,
      G.bodyRight - 10,
      G.bottom,
    ),
    math.pi * 0.15,
    math.pi * 0.7,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = alpha(white, 0.38),
  );

  _paintRim(canvas);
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

void _paintRim(Canvas canvas) {
  const cx = (G.neckLeft + G.neckRight) / 2;
  const rimW = G.neckRight - G.neckLeft + 18;
  final outer = Rect.fromCenter(
    center: const Offset(cx, G.neckTop),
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
void paintBottleComposite(Canvas canvas, Size size, List<Color> layers) {
  paintBottleBack(canvas, size);
  paintLiquidLayers(canvas, layers);
  paintBottleFront(canvas, size);
}
