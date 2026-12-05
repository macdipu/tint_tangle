import 'dart:math' as math;
import 'dart:ui';

import 'package:tint_tangle/core/constants/palette.dart';

import '../art_kit.dart';

const pedestalDesignSize = Size(300, 140);

/// Where the bottle base center sits on the pedestal image (design space).
const pedestalBottleAnchor = Offset(150, 46);

/// Light, mid and dark tones of one shelf material.
class ShelfFinish {
  const ShelfFinish({
    required this.id,
    required this.light,
    required this.mid,
    required this.dark,
  });

  /// File name suffix: `pedestal.png` for brass, `pedestal_<id>.png` otherwise.
  final String id;
  final Color light;
  final Color mid;
  final Color dark;
}

const brassFinish = ShelfFinish(
  id: 'brass',
  light: TintPalette.brassLight,
  mid: TintPalette.brassMid,
  dark: TintPalette.brassDark,
);

/// Cool carved stone (shelf.stone).
const stoneFinish = ShelfFinish(
  id: 'stone',
  light: Color(0xFFB9B4C9),
  mid: Color(0xFF7C7691),
  dark: Color(0xFF45405A),
);

/// Turned warm wood (shelf.wood).
const woodFinish = ShelfFinish(
  id: 'wood',
  light: Color(0xFFC89463),
  mid: Color(0xFF8E5D35),
  dark: Color(0xFF52341C),
);

/// Polished green jade (shelf.jade).
const jadeFinish = ShelfFinish(
  id: 'jade',
  light: Color(0xFF9FE6C6),
  mid: Color(0xFF3FA37E),
  dark: Color(0xFF1C5A45),
);

const shelfFinishes = [brassFinish, stoneFinish, woodFinish, jadeFinish];

/// Two-tier pedestal with a soft contact shadow.
void paintPedestal(
  Canvas canvas,
  Size size, [
  ShelfFinish finish = brassFinish,
]) {
  const cx = 150.0;

  // Contact shadow on the floor.
  canvas.drawOval(
    const Rect.fromLTWH(10, 98, 280, 38),
    Paint()
      ..color = alpha(black, 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
  );

  // Lower tier (wide base).
  _tier(
    canvas,
    center: const Offset(cx, 74),
    rx: 140,
    ry: 28,
    height: 30,
    top: finish.light,
    mid: finish.mid,
    dark: finish.dark,
  );

  // Upper tier (where the bottle stands).
  _tier(
    canvas,
    center: const Offset(cx, 46),
    rx: 104,
    ry: 22,
    height: 22,
    top: lighten(finish.light, 0.12),
    mid: finish.light,
    dark: finish.mid,
  );
}

void _tier(
  Canvas canvas, {
  required Offset center,
  required double rx,
  required double ry,
  required double height,
  required Color top,
  required Color mid,
  required Color dark,
}) {
  final topRect = Rect.fromCenter(
    center: center,
    width: rx * 2,
    height: ry * 2,
  );
  final bottomRect = topRect.shift(Offset(0, height));

  // Side wall: top ellipse edge down to bottom ellipse edge.
  final side = Path()
    ..moveTo(topRect.left, center.dy)
    ..arcTo(bottomRect, 3.14159265, -3.14159265, false)
    ..lineTo(topRect.right, center.dy)
    ..close();

  canvas
    ..drawPath(
      side,
      Paint()
        // Polished turned material: a sharp specular band left of centre
        // (top-left light) and a faint second band from the room behind.
        ..shader = Gradient.linear(
          Offset(topRect.left, 0),
          Offset(topRect.right, 0),
          [
            darken(dark, 0.35),
            dark,
            mid,
            lighten(mid, 0.45),
            lighten(mid, 0.12),
            mid,
            lighten(mid, 0.1),
            dark,
            darken(dark, 0.4),
          ],
          const [0, 0.1, 0.24, 0.32, 0.4, 0.6, 0.72, 0.88, 1],
        ),
    )
    // Dark lip under the top surface.
    ..drawPath(
      side,
      Paint()
        ..shader = Gradient.linear(
          Offset(0, center.dy),
          Offset(0, bottomRect.bottom),
          [alpha(black, 0.0), alpha(black, 0.28)],
        ),
    )
    // Top surface.
    ..drawOval(
      topRect,
      Paint()
        ..shader = Gradient.radial(
          Offset(center.dx - rx * 0.25, center.dy - ry * 0.35),
          rx * 1.1,
          [lighten(top, 0.35), top, mid],
          const [0, 0.5, 1],
        ),
    )
    // Chamfer: the near edge catches the light, the far edge sits in shade.
    ..drawArc(
      topRect,
      0,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..shader = Gradient.linear(
          topRect.centerLeft,
          topRect.centerRight,
          [alpha(white, 0.5), alpha(white, 0.85), alpha(white, 0.35)],
          const [0, 0.35, 1],
        ),
    )
    ..drawArc(
      topRect,
      math.pi,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = alpha(darken(dark, 0.3), 0.45),
    )
    // Recessed dish, darker on its far (top) lip.
    ..drawOval(
      topRect.deflate(rx * 0.18),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..shader = Gradient.linear(
          Offset(0, center.dy - ry),
          Offset(0, center.dy + ry),
          [alpha(darken(mid, 0.5), 0.5), alpha(white, 0.25)],
        ),
    )
    // Crisp dark line where the wall meets what is below.
    ..drawArc(
      bottomRect,
      0,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = alpha(darken(dark, 0.5), 0.6),
    );
}
