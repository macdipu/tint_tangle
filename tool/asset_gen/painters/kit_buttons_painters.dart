import 'dart:math' as math;
import 'dart:ui';

import 'package:tint_tangle/core/constants/palette.dart';

import '../art_kit.dart';
import 'button_painters.dart';

/// Art for the Game UI kit buttons and tags (§14.3): the red wide button for
/// the danger variant, the padlock for LockOverlay and the play disc of the
/// ad badge. Same glossy candy look and top-left light as the other buttons.

const kitIconDesignSize = Size(128, 128);

/// Wide buttons the existing set lacks, keyed by output file name.
final kitWideButtons = <String, void Function(Canvas, Size)>{
  'button_red': candyButton(TintPalette.uiRed),
};

/// Brass padlock with a steel shackle, for locked items.
void paintPadlock(Canvas canvas, Size size) {
  final w = size.width;
  final h = size.height;

  // Shackle: a thick U behind the body, steel with a highlight stroke.
  final shackle = Path()
    ..moveTo(w * 0.30, h * 0.50)
    ..lineTo(w * 0.30, h * 0.34)
    ..arcToPoint(Offset(w * 0.70, h * 0.34), radius: Radius.circular(w * 0.20))
    ..lineTo(w * 0.70, h * 0.50);
  drawShadow(
    canvas,
    shackle,
    blur: 3,
    opacity: 0.35,
    offset: const Offset(2, 4),
  );
  const steel = Color(0xFFB9B3D6);
  canvas
    ..drawPath(
      shackle,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * 0.13
        ..color = darken(steel, 0.6),
    )
    ..drawPath(
      shackle,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * 0.09
        ..shader = Gradient.linear(
          Offset(w * 0.28, 0),
          Offset(w * 0.72, 0),
          [lighten(steel, 0.5), steel, darken(steel, 0.3)],
          const [0, 0.4, 1],
        ),
    );
  // Highlight on the left leg of the shackle (light from the top-left).
  canvas.drawLine(
    Offset(w * 0.285, h * 0.46),
    Offset(w * 0.285, h * 0.34),
    Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * 0.025
      ..color = alpha(white, 0.7),
  );

  // Body.
  final body = RRect.fromLTRBR(
    w * 0.17,
    h * 0.44,
    w * 0.83,
    h * 0.90,
    Radius.circular(w * 0.12),
  );
  final bodyPath = Path()..addRRect(body);
  drawShadow(
    canvas,
    bodyPath,
    blur: 5,
    opacity: 0.45,
    offset: const Offset(3, 6),
  );
  canvas
    // Lip under the face so it reads as a solid block.
    ..drawRRect(
      body.shift(Offset(0, h * 0.03)),
      Paint()..color = TintPalette.brassDark,
    )
    ..drawRRect(
      body,
      Paint()
        ..shader = Gradient.linear(
          body.outerRect.topLeft,
          body.outerRect.bottomRight,
          [
            lighten(TintPalette.gold, 0.35),
            TintPalette.gold,
            TintPalette.brassMid,
            TintPalette.brassDark,
          ],
          const [0, 0.35, 0.75, 1],
        ),
    )
    ..drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.025
        ..color = darken(TintPalette.brassDark, 0.45),
    );

  // Gloss band on the upper body.
  final gloss = RRect.fromLTRBR(
    body.left + w * 0.05,
    body.top + h * 0.03,
    body.right - w * 0.05,
    body.top + body.height * 0.42,
    Radius.circular(w * 0.08),
  );
  canvas.drawRRect(
    gloss,
    Paint()
      ..shader = Gradient.linear(
        gloss.outerRect.topCenter,
        gloss.outerRect.bottomCenter,
        [alpha(white, 0.6), alpha(white, 0.05)],
      ),
  );

  // Keyhole: a dark circle with a tapered slot below it.
  final c = Offset(w * 0.5, h * 0.64);
  final keyhole = Path()
    ..addOval(Rect.fromCircle(center: c, radius: w * 0.065))
    ..moveTo(c.dx - w * 0.035, c.dy)
    ..lineTo(c.dx - w * 0.05, h * 0.80)
    ..lineTo(c.dx + w * 0.05, h * 0.80)
    ..lineTo(c.dx + w * 0.035, c.dy)
    ..close();
  canvas
    ..drawPath(
      keyhole.shift(const Offset(0, 2)),
      Paint()..color = alpha(white, 0.35),
    )
    ..drawPath(keyhole, Paint()..color = const Color(0xFF2A0F45));
}

/// Gold disc with a dark play triangle: the icon on "watch an ad" badges.
void paintAdPlay(Canvas canvas, Size size) {
  final c = Offset(size.width / 2, size.height / 2);
  final r = size.width * 0.42;
  final disc = Path()..addOval(Rect.fromCircle(center: c, radius: r));
  drawShadow(canvas, disc, blur: 4, offset: const Offset(2, 5));
  canvas
    ..drawCircle(
      c,
      r,
      Paint()
        ..shader = Gradient.radial(
          c + Offset(-r * 0.4, -r * 0.45),
          r * 1.6,
          [
            lighten(TintPalette.gold, 0.45),
            TintPalette.gold,
            TintPalette.goldDark,
          ],
          const [0, 0.45, 1],
        ),
    )
    ..drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.04
        ..color = darken(TintPalette.goldDark, 0.45),
    );

  // Gloss crescent on the top-left.
  canvas.drawOval(
    Rect.fromCenter(
      center: c + Offset(-r * 0.15, -r * 0.45),
      width: r * 1.2,
      height: r * 0.6,
    ),
    Paint()
      ..shader = Gradient.linear(c + Offset(0, -r), c, [
        alpha(white, 0.65),
        alpha(white, 0),
      ]),
  );

  // Play triangle, nudged right so it looks centred.
  final t = r * 0.5;
  final tri = Path();
  for (var i = 0; i < 3; i++) {
    final a = i * 2 * math.pi / 3;
    final p = c + Offset(t * 0.18 + math.cos(a) * t, math.sin(a) * t);
    if (i == 0) {
      tri.moveTo(p.dx, p.dy);
    } else {
      tri.lineTo(p.dx, p.dy);
    }
  }
  tri.close();
  canvas
    ..drawPath(
      tri,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = size.width * 0.06
        ..color = const Color(0xFF2A0F45),
    )
    ..drawPath(tri, Paint()..color = const Color(0xFF2A0F45));
}
