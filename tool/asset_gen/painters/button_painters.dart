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

  // Drop shadow.
  canvas.drawRRect(
    lipRect.shift(const Offset(0, 6)),
    Paint()
      ..color = alpha(black, 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
  );

  // Dark lip (the bottom edge that makes the button look raised).
  canvas
    ..drawRRect(lipRect, Paint()..color = darken(base, 0.45))
    ..drawRRect(
      lipRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = darken(base, 0.65),
    )
    // Face.
    ..drawRRect(
      face,
      Paint()
        ..shader = Gradient.linear(
          face.outerRect.topCenter,
          face.outerRect.bottomCenter,
          [lighten(base, 0.28), base, darken(base, 0.12)],
          const [0, 0.5, 1],
        ),
    )
    // Outline.
    ..drawRRect(
      face,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = darken(base, 0.5),
    );

  // Gloss on the top half.
  final gloss = RRect.fromLTRBR(
    face.left + 10,
    face.top + 7,
    face.right - 10,
    face.top + face.height * 0.52,
    Radius.circular(face.height * 0.3),
  );
  canvas
    ..drawRRect(
      gloss,
      Paint()
        ..shader = Gradient.linear(
          gloss.outerRect.topCenter,
          gloss.outerRect.bottomCenter,
          [alpha(white, 0.55), alpha(white, 0.08)],
        ),
    )
    // Inner bottom glow.
    ..drawRRect(
      face.deflate(4),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..shader = Gradient.linear(
          face.outerRect.topCenter,
          face.outerRect.bottomCenter,
          [alpha(white, 0.0), alpha(white, 0.30)],
          const [0.6, 1],
        ),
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
