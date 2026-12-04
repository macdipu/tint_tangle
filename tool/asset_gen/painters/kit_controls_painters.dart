import 'dart:math' as math;
import 'dart:ui';

import 'package:tint_tangle/core/constants/palette.dart';
import 'package:tint_tangle/ui_kit/controls/tab_sign_geometry.dart';

import '../art_kit.dart';

typedef _S = TabSignGeometry;

// Warm lab wood, a shade redder than the palette brown so it reads as wood
// and not as the brown potion.
const _woodLight = Color(0xFFC98A52);
const _woodMid = Color(0xFF9B5E33);
const _woodDark = Color(0xFF5E3519);
const _rope = Color(0xFFD9B27A);
const _ropeDark = Color(0xFF8A6438);

/// Hanging wooden sign for `GameTabs`: two ropes from the rail to brass nails
/// and a bevelled plank, lit from the top-left. Drawn in [_S.designSize].
void paintTabSign(Canvas canvas, Size size) {
  final plank = RRect.fromRectAndRadius(
    _S.plank,
    const Radius.circular(_S.plankRadius),
  );
  final plankPath = Path()..addRRect(plank);

  drawShadow(
    canvas,
    plankPath,
    blur: 3,
    opacity: 0.45,
    offset: const Offset(2, 4),
  );

  for (final x in [_S.ropeLeftX, _S.ropeRightX]) {
    _drawRope(canvas, x);
  }

  // Body: vertical light falloff, lighter at the top-left.
  canvas.drawRRect(
    plank,
    Paint()
      ..shader = Gradient.linear(
        _S.plank.topLeft,
        _S.plank.bottomLeft,
        [_woodLight, _woodMid, darken(_woodMid, 0.15)],
        const [0, 0.55, 1],
      ),
  );

  // Grain: straight horizontal streaks, so 9-slice stretching keeps them
  // continuous. Seeded for deterministic output.
  final rnd = math.Random(7);
  canvas
    ..save()
    ..clipRRect(plank);
  for (var y = _S.plank.top + 5; y < _S.plank.bottom - 3; y += 3.2) {
    final dark = rnd.nextBool();
    canvas.drawLine(
      Offset(_S.plank.left, y + rnd.nextDouble()),
      Offset(_S.plank.right, y + rnd.nextDouble()),
      Paint()
        ..strokeWidth = 0.6 + rnd.nextDouble() * 0.9
        ..color = dark
            ? alpha(_woodDark, 0.18 + rnd.nextDouble() * 0.2)
            : alpha(_woodLight, 0.12 + rnd.nextDouble() * 0.15),
    );
  }
  // Knots only in the corner slices, which are never stretched.
  for (final c in const [Offset(24, 64), Offset(96, 50)]) {
    canvas
      ..drawOval(
        Rect.fromCenter(center: c, width: 9, height: 4.5),
        Paint()..color = alpha(_woodDark, 0.45),
      )
      ..drawOval(
        Rect.fromCenter(center: c, width: 15, height: 7.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = alpha(_woodDark, 0.3),
      );
  }
  canvas.restore();

  // Bevel: bright top-left edge, dark bottom-right edge.
  canvas
    ..save()
    ..clipRRect(plank)
    ..drawRRect(
      plank.shift(const Offset(1.5, 2)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = alpha(white, 0.28),
    )
    ..drawRRect(
      plank.shift(const Offset(-1.5, -2.5)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = alpha(_woodDark, 0.6),
    )
    ..restore()
    ..drawRRect(
      plank,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = darken(_woodDark, 0.35),
    );

  for (final x in [_S.ropeLeftX, _S.ropeRightX]) {
    _nail(canvas, Offset(x, _S.nailY));
  }
}

void _drawRope(Canvas canvas, double x) {
  const top = 0.0;
  const bottom = _S.nailY;
  canvas.drawLine(
    Offset(x, top),
    Offset(x, bottom),
    Paint()
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = _rope,
  );
  // Twist marks.
  final twist = Paint()
    ..strokeWidth = 1.1
    ..color = alpha(_ropeDark, 0.8);
  for (var y = top + 1.5; y < bottom - 2; y += 3) {
    canvas.drawLine(Offset(x - 2, y), Offset(x + 2, y + 2), twist);
  }
  // Highlight on the lit side.
  canvas.drawLine(
    Offset(x - 1, top),
    Offset(x - 1, bottom - 2),
    Paint()
      ..strokeWidth = 0.8
      ..color = alpha(white, 0.35),
  );
}

void _nail(Canvas canvas, Offset c) {
  canvas
    ..drawCircle(c.translate(0.8, 1.2), 4.2, Paint()..color = alpha(black, 0.4))
    ..drawCircle(
      c,
      4,
      Paint()
        ..shader = Gradient.radial(
          c.translate(-1.4, -1.4),
          5,
          [TintPalette.brassLight, TintPalette.brassMid, TintPalette.brassDark],
          const [0, 0.5, 1],
        ),
    )
    ..drawCircle(
      c.translate(-1.3, -1.3),
      1.1,
      Paint()..color = alpha(white, 0.85),
    );
}
