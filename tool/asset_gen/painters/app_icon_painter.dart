import 'dart:ui';

import 'package:tint_tangle/features/game/flame/render/bottle_geometry.dart';

import '../art_kit.dart';
import 'bottle_painters.dart';

const appIconDesignSize = Size(512, 512);
const featureGraphicDesignSize = Size(1024, 500);

const _icon3 = <List<Color>>[
  [Color(0xFF3FBF5F), Color(0xFFE6452F)],
  [Color(0xFFFFE14D), Color(0xFFFFE14D), Color(0xFF8E4DFF)],
  [Color(0xFF4DB5FF), Color(0xFF8E4DFF), Color(0xFF8E4DFF)],
  [Color(0xFFE040C8), Color(0xFFFF8FB8), Color(0xFFF59E0B), Color(0xFF14B8A6)],
];

void _bottleAt(
  Canvas canvas, {
  required Offset center,
  required double height,
  required double tilt,
  required List<Color> layers,
}) {
  final k = height / BottleGeometry.designSize.height;
  canvas
    ..save()
    ..translate(center.dx, center.dy)
    ..rotate(tilt)
    ..scale(k)
    ..translate(
      -BottleGeometry.designSize.width / 2,
      -BottleGeometry.designSize.height / 2,
    );
  paintBottleComposite(canvas, BottleGeometry.designSize, layers);
  canvas.restore();
}

void _glowBackground(Canvas canvas, Size size) {
  canvas..drawRect(
    Offset.zero & size,
    Paint()
      ..shader = Gradient.radial(
        Offset(size.width / 2, size.height * 0.55),
        size.longestSide * 0.75,
        [
          const Color(0xFF8A4FE0),
          const Color(0xFF3A1670),
          const Color(0xFF170733),
        ],
        const [0, 0.55, 1],
      ),
  );
  final stars = <Offset>[
    Offset(size.width * 0.14, size.height * 0.2),
    Offset(size.width * 0.86, size.height * 0.16),
    Offset(size.width * 0.78, size.height * 0.52),
    Offset(size.width * 0.1, size.height * 0.62),
    Offset(size.width * 0.5, size.height * 0.1),
  ];
  for (final s in stars) {
    final r = size.shortestSide * 0.022;
    final path = Path()
      ..moveTo(s.dx, s.dy - r)
      ..quadraticBezierTo(s.dx, s.dy, s.dx + r, s.dy)
      ..quadraticBezierTo(s.dx, s.dy, s.dx, s.dy + r)
      ..quadraticBezierTo(s.dx, s.dy, s.dx - r, s.dy)
      ..quadraticBezierTo(s.dx, s.dy, s.dx, s.dy - r)
      ..close();
    canvas
      ..drawCircle(
        s,
        r,
        Paint()
          ..color = alpha(const Color(0xFFFFE9A8), 0.25)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.7),
      )
      ..drawPath(path, Paint()..color = alpha(white, 0.9));
  }
}

/// Launcher icon: three potion bottles on a magic glow.
void paintAppIcon(Canvas canvas, Size size) {
  _glowBackground(canvas, size);
  _bottleAt(
    canvas,
    center: const Offset(150, 290),
    height: 290,
    tilt: -0.13,
    layers: _icon3[0],
  );
  _bottleAt(
    canvas,
    center: const Offset(362, 290),
    height: 290,
    tilt: 0.13,
    layers: _icon3[2],
  );
  _bottleAt(
    canvas,
    center: const Offset(256, 270),
    height: 370,
    tilt: 0,
    layers: _icon3[1],
  );
}

/// Font family the store graphics use for text. The generator test loads
/// assets/fonts/Fredoka-Bold.ttf under this name before painting.
const storeTitleFont = 'FredokaStore';

/// Play Store feature graphic: title on the left, a bottle trio on the right.
///
/// Text stays in the left half so Play's centred play-button overlay and
/// the rounded crop never hide the title.
void paintFeatureGraphic(Canvas canvas, Size size) {
  _glowBackground(canvas, size);
  const spots = <(double, double, double, double, int)>[
    (690, 285, -0.10, 300, 0),
    (930, 285, 0.10, 300, 3),
    (810, 255, 0, 380, 1),
  ];
  for (final (x, y, tilt, h, i) in spots) {
    _bottleAt(
      canvas,
      center: Offset(x, y),
      height: h,
      tilt: tilt,
      layers: _icon3[i],
    );
  }
  _text(
    canvas,
    'Tint Tangle',
    at: const Offset(60, 140),
    width: 580,
    fontSize: 100,
    color: white,
    shadow: true,
  );
  _text(
    canvas,
    'Pour, sort and unmix potions',
    at: const Offset(66, 280),
    width: 580,
    fontSize: 36,
    color: const Color(0xFFFFE14D),
  );
}

void _text(
  Canvas canvas,
  String text, {
  required Offset at,
  required double width,
  required double fontSize,
  required Color color,
  bool shadow = false,
}) {
  final builder =
      ParagraphBuilder(
          ParagraphStyle(fontFamily: storeTitleFont, fontSize: fontSize),
        )
        ..pushStyle(
          TextStyle(
            color: color,
            fontFamily: storeTitleFont,
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            shadows: shadow
                ? [
                    Shadow(
                      color: alpha(black, 0.45),
                      offset: const Offset(0, 6),
                      blurRadius: 10,
                    ),
                  ]
                : null,
          ),
        )
        ..addText(text);
  final paragraph = builder.build()..layout(ParagraphConstraints(width: width));
  canvas.drawParagraph(paragraph, at);
}
