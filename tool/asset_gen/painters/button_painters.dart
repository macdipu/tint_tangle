import 'dart:ui';

import 'package:tint_tangle/core/constants/palette.dart';

import '../art_kit.dart';

const buttonDesignSize = Size(480, 168);
const roundButtonDesignSize = Size(168, 168);

/// Glossy "candy" pill button: lip, gradient face, gloss, outline.
void Function(Canvas, Size) candyButton(Color base) {
  return (canvas, size) {
    final r = Radius.circular(size.height * 0.34);
    const lip = 14.0;
    const margin = 10.0;
    final face = RRect.fromLTRBR(
      margin,
      margin,
      size.width - margin,
      size.height - margin - lip,
      r,
    );
    _paintCandy(canvas, face, base, lip);
  };
}

/// Round icon button.
void Function(Canvas, Size) roundCandyButton(Color base) {
  return (canvas, size) {
    const margin = 10.0;
    const lip = 12.0;
    final face = RRect.fromLTRBR(
      margin,
      margin,
      size.width - margin,
      size.height - margin - lip,
      Radius.circular(size.width),
    );
    _paintCandy(canvas, face, base, lip);
  };
}

void _paintCandy(Canvas canvas, RRect face, Color base, double lip) {
  final lipRect = face.shift(Offset(0, lip));
  final box = face.outerRect;

  // Soft drop shadow, then a tight contact shadow right under the lip: the
  // pair makes the button sit on the screen instead of floating.
  canvas
    ..drawRRect(
      lipRect.shift(const Offset(0, 6)),
      Paint()
        ..color = alpha(black, 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    )
    ..drawRRect(
      lipRect.shift(const Offset(0, 2)).deflate(2),
      Paint()
        ..color = alpha(black, 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );

  // Lip: the side wall of the button, lit from the left like everything
  // else, darkest at the bottom right.
  canvas
    ..drawRRect(
      lipRect,
      Paint()
        ..shader = Gradient.linear(
          box.centerLeft,
          box.centerRight,
          [darken(base, 0.3), darken(base, 0.42), darken(base, 0.58)],
          const [0, 0.5, 1],
        ),
    )
    // Bounce light along the bottom edge of the lip.
    ..save()
    ..clipRRect(lipRect)
    ..drawRRect(
      lipRect.shift(const Offset(0, -3)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..shader = Gradient.linear(
          Offset(0, lipRect.bottom - 8),
          Offset(0, lipRect.bottom),
          [alpha(white, 0), alpha(lighten(base, 0.3), 0.35)],
        ),
    )
    ..restore()
    ..drawRRect(
      lipRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = darken(base, 0.65),
    );

  // Face: lit from the top, then shaded like a low dome so the middle
  // bulges towards the viewer.
  canvas
    ..drawRRect(
      face,
      Paint()
        ..shader = Gradient.linear(
          box.topCenter,
          box.bottomCenter,
          [lighten(base, 0.3), base, darken(base, 0.14)],
          const [0, 0.5, 1],
        ),
    )
    ..save()
    ..clipRRect(face)
    // Inner shadow on the lower right rim.
    ..drawRRect(
      face.shift(const Offset(-4, -6)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..color = alpha(darken(base, 0.55), 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    )
    // Inner bevel catching light on the upper left rim.
    ..drawRRect(
      face.shift(const Offset(3, 4)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = alpha(lighten(base, 0.6), 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    )
    ..restore()
    // Outline.
    ..drawRRect(
      face,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = darken(base, 0.5),
    );

  // Glassy gloss on the top half, with a soft curved lower edge.
  final gloss = RRect.fromLTRBR(
    face.left + 12,
    face.top + 6,
    face.right - 12,
    face.top + face.height * 0.5,
    Radius.circular(face.height * 0.3),
  );
  canvas
    ..drawRRect(
      gloss,
      Paint()
        ..shader = Gradient.linear(
          gloss.outerRect.topCenter,
          gloss.outerRect.bottomCenter,
          [alpha(white, 0.62), alpha(white, 0.2), alpha(white, 0.04)],
          const [0, 0.55, 1],
        ),
    )
    // Specular hot spot where the key light hits, top left.
    ..drawOval(
      Rect.fromCenter(
        center: Offset(
          face.left + face.height * 0.42,
          face.top + face.height * 0.2,
        ),
        width: face.height * 0.36,
        height: face.height * 0.16,
      ),
      Paint()
        ..color = alpha(white, 0.75)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
}

/// All button variants shipped with the game.
final buttonVariants = <String, void Function(Canvas, Size)>{
  'button_green': candyButton(TintPalette.uiGreen),
  'button_purple': candyButton(TintPalette.uiPurple),
  'button_gold': candyButton(TintPalette.gold),
  'button_blue': candyButton(TintPalette.uiBlue),
};

final roundButtonVariants = <String, void Function(Canvas, Size)>{
  'round_green': roundCandyButton(TintPalette.uiGreen),
  'round_purple': roundCandyButton(TintPalette.uiPurple),
  'round_gold': roundCandyButton(TintPalette.gold),
  'round_blue': roundCandyButton(TintPalette.uiBlue),
  'round_red': roundCandyButton(TintPalette.uiRed),
};
