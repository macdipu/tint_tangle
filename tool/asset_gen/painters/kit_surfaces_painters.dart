import 'dart:math' as math;
import 'dart:ui';

import 'package:tint_tangle/core/constants/palette.dart';
import 'package:tint_tangle/ui_kit/surfaces/surface_art.dart';

import '../art_kit.dart';
import 'button_painters.dart';

// Art for lib/ui_kit/surfaces. Panels and the ribbon are 9-sliced at
// runtime: anything that must keep its shape (rivets, bevel corners, gloss,
// folded ends) stays outside the centre slices in surface_art.dart, and
// everything inside them is flat or a straight gradient so it can stretch.

const _wood = Color(0xFF7A4526);
const _parchment = Color(0xFFF4E4C1);
const _glassTop = Color(0xFF3D1C6B);
const _glassBottom = Color(0xFF1C0936);

// Frame geometry shared by both panel styles (design space 120 x 120). The
// bottom margin is 2 px deeper so the drop shadow has room.
final _outer = RRect.fromLTRBR(6, 6, 114, 112, const Radius.circular(16));
final _inner = RRect.fromLTRBR(24, 24, 96, 94, const Radius.circular(6));
const _rivets = [
  Offset(15, 15),
  Offset(105, 15),
  Offset(15, 103),
  Offset(105, 103),
];

/// Wood frame with brass rivets around a parchment sheet.
void paintPanelWood(Canvas canvas, Size size) {
  drawShadow(
    canvas,
    Path()..addRRect(_outer),
    blur: 4,
    opacity: 0.5,
    offset: const Offset(1.5, 3),
  );
  canvas.drawRRect(
    _outer,
    Paint()
      ..shader = Gradient.linear(
        _outer.outerRect.topCenter,
        _outer.outerRect.bottomCenter,
        [lighten(_wood, 0.2), _wood, darken(_wood, 0.3)],
        const [0, 0.45, 1],
      ),
  );
  // Grain as rings that follow the frame, so stretching keeps them straight.
  for (var i = 0; i < 5; i++) {
    canvas.drawRRect(
      _outer.deflate(3 + i * 3.2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = i.isEven ? 1.2 : 0.8
        ..color = alpha(darken(_wood, 0.5), i.isEven ? 0.35 : 0.2),
    );
  }
  _frameEdges(canvas, darken(_wood, 0.65));

  // Groove the sheet sits in.
  canvas.drawRRect(_inner.inflate(3), Paint()..color = darken(_wood, 0.5));
  canvas
    ..save()
    ..clipRRect(_inner)
    ..drawRRect(_inner, Paint()..color = _parchment)
    // The frame stands above the sheet and light comes from the top-left,
    // so its shadow falls on the sheet's top and left edges.
    ..drawRRect(
      _inner.shift(const Offset(2, 2)).inflate(2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = alpha(darken(_wood, 0.3), 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    )
    ..restore();

  for (final c in _rivets) {
    _rivet(canvas, c, TintPalette.brassLight, TintPalette.brassDark);
  }
}

/// Polished brass frame around dark lab glass.
void paintPanelBrass(Canvas canvas, Size size) {
  drawShadow(
    canvas,
    Path()..addRRect(_outer),
    blur: 4,
    opacity: 0.55,
    offset: const Offset(1.5, 3),
  );
  canvas
    ..drawRRect(
      _outer,
      Paint()
        ..shader = Gradient.linear(
          _outer.outerRect.topLeft,
          _outer.outerRect.bottomRight,
          [
            lighten(TintPalette.brassLight, 0.35),
            TintPalette.brassLight,
            TintPalette.brassMid,
            TintPalette.brassDark,
          ],
          const [0, 0.3, 0.65, 1],
        ),
    )
    // A raised middle band makes the frame read as a moulding.
    ..drawRRect(
      _outer.deflate(8),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = alpha(white, 0.3),
    )
    ..drawRRect(
      _outer.deflate(10),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = alpha(darken(TintPalette.brassDark, 0.4), 0.45),
    );
  _frameEdges(canvas, darken(TintPalette.brassDark, 0.55));

  canvas
    ..drawRRect(
      _inner.inflate(3),
      Paint()..color = darken(TintPalette.brassDark, 0.45),
    )
    ..save()
    ..clipRRect(_inner)
    ..drawRRect(
      _inner,
      Paint()
        ..shader = Gradient.linear(
          _inner.outerRect.topCenter,
          _inner.outerRect.bottomCenter,
          const [_glassTop, _glassBottom],
        ),
    )
    ..drawRRect(
      _inner.shift(const Offset(2, 2)).inflate(2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = alpha(black, 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    )
    // Thin bright line where the glass meets the bottom rim.
    ..drawLine(
      Offset(_inner.left, _inner.bottom - 1),
      Offset(_inner.right, _inner.bottom - 1),
      Paint()
        ..strokeWidth = 1.2
        ..color = alpha(TintPalette.backgroundGlow, 0.6),
    )
    ..restore();

  // Glass gloss: a curved glint in the top-left corner only, so it never
  // stretches.
  final glint = Path()
    ..moveTo(_inner.left + 5, _inner.top + 15)
    ..quadraticBezierTo(
      _inner.left + 5,
      _inner.top + 5,
      _inner.left + 15,
      _inner.top + 5,
    );
  canvas.drawPath(
    glint,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = alpha(white, 0.45),
  );

  for (final c in _rivets) {
    _rivet(
      canvas,
      c,
      lighten(TintPalette.brassLight, 0.2),
      darken(TintPalette.brassDark, 0.2),
    );
  }
}

/// Top-left highlight and dark outline on the outer edge of a frame.
void _frameEdges(Canvas canvas, Color outline) {
  canvas
    ..drawRRect(
      _outer.deflate(1.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..shader = Gradient.linear(
          _outer.outerRect.topLeft,
          _outer.outerRect.bottomRight,
          [alpha(white, 0.55), alpha(white, 0), alpha(black, 0.3)],
          const [0, 0.5, 1],
        ),
    )
    ..drawRRect(
      _outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = outline,
    );
}

void _rivet(Canvas canvas, Offset c, Color light, Color dark) {
  canvas
    ..drawCircle(c.translate(0.8, 1.2), 4.6, Paint()..color = alpha(black, 0.4))
    ..drawCircle(
      c,
      4.5,
      Paint()
        ..shader = Gradient.radial(
          c.translate(-1.5, -1.5),
          6,
          [lighten(light, 0.5), light, dark],
          const [0, 0.4, 1],
        ),
    )
    ..drawCircle(
      c,
      4.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = darken(dark, 0.4),
    );
}

const _ribbonBase = Color(0xFFC8324F);

/// Banner with folded ends. Only the middle of the band stretches.
void paintRibbon(Canvas canvas, Size size) {
  final w = size.width;
  const top = 4.0;
  const bottom = 44.0;
  const bandInset = 22.0;
  const tailTop = 16.0;
  const tailBottom = 56.0;
  const tailInner = 38.0;

  Path tail({required bool left}) {
    double x(double v) => left ? v : w - v;
    return Path()
      ..moveTo(x(0), tailTop)
      ..lineTo(x(tailInner), tailTop)
      ..lineTo(x(tailInner), tailBottom)
      ..lineTo(x(0), tailBottom)
      ..lineTo(x(12), (tailTop + tailBottom) / 2)
      ..close();
  }

  // The fold: a dark triangle where the band turns behind into the tail.
  Path fold({required bool left}) {
    double x(double v) => left ? v : w - v;
    return Path()
      ..moveTo(x(bandInset), bottom)
      ..lineTo(x(tailInner), bottom)
      ..lineTo(x(tailInner), tailBottom)
      ..close();
  }

  final band = RRect.fromLTRBR(
    bandInset,
    top,
    w - bandInset,
    bottom,
    const Radius.circular(4),
  );
  final outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..strokeJoin = StrokeJoin.round
    ..color = darken(_ribbonBase, 0.65);

  final all = Path()
    ..addPath(tail(left: true), Offset.zero)
    ..addPath(tail(left: false), Offset.zero)
    ..addRRect(band);
  drawShadow(canvas, all, blur: 3, opacity: 0.45, offset: const Offset(1, 3));

  for (final left in [true, false]) {
    final t = tail(left: left);
    canvas
      ..drawPath(
        t,
        Paint()
          ..shader = Gradient.linear(
            const Offset(0, tailTop),
            const Offset(0, tailBottom),
            [darken(_ribbonBase, 0.15), darken(_ribbonBase, 0.4)],
          ),
      )
      ..drawPath(t, outline)
      ..drawPath(fold(left: left), Paint()..color = darken(_ribbonBase, 0.6));
  }

  canvas
    ..drawRRect(
      band,
      Paint()
        ..shader = Gradient.linear(
          const Offset(0, top),
          const Offset(0, bottom),
          [lighten(_ribbonBase, 0.25), _ribbonBase, darken(_ribbonBase, 0.2)],
          const [0, 0.5, 1],
        ),
    )
    // Gloss on the upper half of the band.
    ..drawRect(
      Rect.fromLTRB(band.left + 2, top + 2, band.right - 2, top + 16),
      Paint()
        ..shader = Gradient.linear(
          const Offset(0, top + 2),
          const Offset(0, top + 16),
          [alpha(white, 0.35), alpha(white, 0)],
        ),
    );
  // Gold trim along both long edges.
  final trim = Paint()
    ..strokeWidth = 2.2
    ..color = TintPalette.gold;
  canvas
    ..drawLine(
      Offset(band.left + 3, top + 4),
      Offset(band.right - 3, top + 4),
      trim,
    )
    ..drawLine(
      Offset(band.left + 3, bottom - 4),
      Offset(band.right - 3, bottom - 4),
      trim..color = TintPalette.goldDark,
    )
    ..drawRRect(band, outline);
}

/// Round red candy button with a white X, same art as the round buttons.
void paintCloseButton(Canvas canvas, Size size) {
  roundCandyButton(TintPalette.uiRed)(canvas, size);
  // The face centre of a round candy button (10 px margin, 12 px lip).
  final c = Offset(size.width / 2, (size.height - 12) / 2);
  const arm = 24.0;
  final cross = Path()
    ..moveTo(c.dx - arm, c.dy - arm)
    ..lineTo(c.dx + arm, c.dy + arm)
    ..moveTo(c.dx + arm, c.dy - arm)
    ..lineTo(c.dx - arm, c.dy + arm);
  canvas
    ..drawPath(
      cross,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 20
        ..strokeCap = StrokeCap.round
        ..color = darken(TintPalette.uiRed, 0.6),
    )
    ..drawPath(
      cross,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round
        ..color = white,
    );
}

const toastIconDesignSize = Size(96, 96);

/// Little gold TV with a play triangle: "watch an ad".
void paintToastAd(Canvas canvas, Size size) {
  final body = RRect.fromLTRBR(8, 22, 88, 82, const Radius.circular(14));
  final antenna = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 5
    ..strokeCap = StrokeCap.round
    ..color = darken(TintPalette.goldDark, 0.45);
  canvas
    ..drawLine(const Offset(48, 22), const Offset(32, 6), antenna)
    ..drawLine(const Offset(48, 22), const Offset(64, 6), antenna);
  drawShadow(
    canvas,
    Path()..addRRect(body),
    blur: 3,
    offset: const Offset(2, 4),
  );
  canvas.drawRRect(
    body,
    Paint()
      ..shader = Gradient.linear(
        body.outerRect.topLeft,
        body.outerRect.bottomRight,
        [
          lighten(TintPalette.gold, 0.35),
          TintPalette.gold,
          TintPalette.goldDark,
        ],
        const [0, 0.45, 1],
      ),
  );
  final screen = RRect.fromLTRBR(18, 31, 78, 73, const Radius.circular(8));
  canvas
    ..drawRRect(
      screen,
      Paint()
        ..shader = Gradient.linear(
          screen.outerRect.topCenter,
          screen.outerRect.bottomCenter,
          const [_glassTop, _glassBottom],
        ),
    )
    ..drawPath(
      Path()
        ..moveTo(41, 40)
        ..lineTo(60, 52)
        ..lineTo(41, 64)
        ..close(),
      Paint()..color = white,
    )
    ..drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = darken(TintPalette.goldDark, 0.5),
    );
}

/// Blue glass orb with an "i".
void paintToastInfo(Canvas canvas, Size size) {
  const c = Offset(48, 48);
  const r = 40.0;
  drawShadow(
    canvas,
    Path()..addOval(Rect.fromCircle(center: c, radius: r)),
    blur: 3,
    offset: const Offset(2, 4),
  );
  canvas
    ..drawCircle(
      c,
      r,
      Paint()
        ..shader = Gradient.radial(
          c.translate(-12, -14),
          r * 1.4,
          [
            lighten(TintPalette.uiBlue, 0.4),
            TintPalette.uiBlue,
            darken(TintPalette.uiBlue, 0.45),
          ],
          const [0, 0.45, 1],
        ),
    )
    ..drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = darken(TintPalette.uiBlue, 0.65),
    )
    ..drawArc(
      Rect.fromCircle(center: c, radius: r - 8),
      math.pi * 1.05,
      math.pi * 0.45,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = alpha(white, 0.5),
    );
  final letter = Path()
    ..addOval(Rect.fromCircle(center: const Offset(48, 29), radius: 7))
    ..addRRect(RRect.fromLTRBR(41, 41, 55, 74, const Radius.circular(5)));
  canvas
    ..drawPath(
      letter,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = darken(TintPalette.uiBlue, 0.7),
    )
    ..drawPath(letter, Paint()..color = white);
}

/// Every surface asset: file path, design size and painter.
final surfaceArt = <String, (Size design, void Function(Canvas, Size) paint)>{
  SurfaceArt.panelWood: (SurfaceArt.panelSize, paintPanelWood),
  SurfaceArt.panelBrass: (SurfaceArt.panelSize, paintPanelBrass),
  SurfaceArt.ribbon: (SurfaceArt.ribbonSize, paintRibbon),
  SurfaceArt.closeButton: (roundButtonDesignSize, paintCloseButton),
  SurfaceArt.toastAd: (toastIconDesignSize, paintToastAd),
  SurfaceArt.toastInfo: (toastIconDesignSize, paintToastInfo),
};

/// Logical size each asset is shown at, so it is written at 3x of that.
Size surfaceArtLogicalSize(String path) => switch (path) {
  SurfaceArt.closeButton => const Size.square(SurfaceArt.closeButtonSize),
  SurfaceArt.toastAd ||
  SurfaceArt.toastInfo => const Size.square(SurfaceArt.toastIconSize),
  _ => surfaceArt[path]!.$1,
};
