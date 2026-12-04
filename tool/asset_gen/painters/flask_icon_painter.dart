import 'dart:math' as math;
import 'dart:ui';

import 'package:tint_tangle/core/constants/palette.dart';

import '../art_kit.dart';

/// Launcher icon, adaptive layers and splash mark: one round alchemy flask
/// whose three potion layers twist into each other ("tangle").
///
/// Everything is drawn in the adaptive-icon space: 108 dp mapped to 432
/// units. Launchers mask the outer part, so the artwork stays inside the
/// central safe circle (66 dp = radius 132 units around the center).
const flaskIconDesignSize = Size(432, 432);

const _center = Offset(216, 216);
const _bulbCenter = Offset(216, 252);
const _bulbRadius = 90.0;
const _liquidRadius = 78.0;

const _layerColors = [
  Color(0xFFE040C8), // magenta (top)
  Color(0xFFFFC23D), // gold
  Color(0xFF14B8A6), // teal (bottom)
];

Path _flaskPath() {
  final bulb = Path()
    ..addOval(Rect.fromCircle(center: _bulbCenter, radius: _bulbRadius));
  final neck = Path()
    ..addRRect(RRect.fromLTRBR(192, 104, 240, 190, const Radius.circular(6)));
  return Path.combine(PathOperation.union, bulb, neck);
}

/// Wavy line across the bulb at [y]; closed below so it can be filled.
Path _band(double y, double amp, double phase) {
  const left = 120.0;
  const right = 312.0;
  final path = Path()..moveTo(left, y);
  for (var x = left; x <= right; x += 4) {
    path.lineTo(x, y + amp * math.sin((x - left) / 34 + phase));
  }
  return path
    ..lineTo(right, 360)
    ..lineTo(left, 360)
    ..close();
}

Path _sparkle(Offset c, double r) => Path()
  ..moveTo(c.dx, c.dy - r)
  ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
  ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
  ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
  ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
  ..close();

void _drawSparkle(Canvas canvas, Offset c, double r, Color color) {
  canvas
    ..drawCircle(
      c,
      r * 0.9,
      Paint()
        ..color = alpha(color, 0.45)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.8),
    )
    ..drawPath(_sparkle(c, r), Paint()..color = color);
}

/// Adaptive background layer: deep purple glow with soft bokeh.
void paintIconBackground(Canvas canvas, Size size) {
  canvas.drawRect(
    Offset.zero & size,
    Paint()
      ..shader = Gradient.radial(
        Offset(size.width / 2, size.height * 0.46),
        size.longestSide * 0.72,
        const [Color(0xFF9257F0), Color(0xFF451A85), Color(0xFF180734)],
        const [0, 0.5, 1],
      ),
  );
  const bokeh = [(0.18, 0.22, 0.10), (0.84, 0.30, 0.07), (0.78, 0.82, 0.12)];
  for (final (x, y, r) in bokeh) {
    canvas.drawCircle(
      Offset(size.width * x, size.height * y),
      size.shortestSide * r,
      Paint()..color = alpha(white, 0.06),
    );
  }
}

/// Adaptive foreground layer (also the splash mark): the flask, its shadow
/// and sparkles on a transparent canvas.
void paintIconForeground(Canvas canvas, Size size) {
  canvas
    ..save()
    ..scale(
      size.width / flaskIconDesignSize.width,
      size.height / flaskIconDesignSize.height,
    );
  final flask = _flaskPath();

  // Shadow on the "table".
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(216, 344), width: 170, height: 26),
    Paint()
      ..color = alpha(black, 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
  );

  // Glass body.
  canvas.drawPath(
    flask,
    Paint()
      ..shader = Gradient.linear(
        const Offset(126, 0),
        const Offset(306, 0),
        [alpha(white, 0.20), alpha(white, 0.06), alpha(white, 0.14)],
        const [0, 0.6, 1],
      ),
  );

  // Liquid: three twisted layers inside the bulb.
  canvas
    ..save()
    ..clipPath(
      Path()
        ..addOval(Rect.fromCircle(center: _bulbCenter, radius: _liquidRadius)),
    );
  const tops = [214.0, 252.0, 290.0];
  const amps = [4.0, 9.0, 9.0];
  const phases = [0.0, 0.6, 2.4];
  for (var i = 0; i < 3; i++) {
    final c = _layerColors[i];
    final band = _band(tops[i], amps[i], phases[i]);
    canvas
      ..drawPath(
        band,
        Paint()
          ..shader = Gradient.linear(
            Offset(0, tops[i] - 10),
            const Offset(0, 340),
            [lighten(c, 0.25), c, darken(c, 0.35)],
            const [0, 0.35, 1],
          ),
      )
      // Bright seam on top of each layer.
      ..drawPath(
        _band(tops[i], amps[i], phases[i]),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = alpha(lighten(c, 0.6), 0.7),
      );
  }
  // Bubbles.
  const bubbles = [
    (188.0, 304.0, 6.0),
    (244.0, 318.0, 4.0),
    (230.0, 270.0, 3.0),
  ];
  for (final (x, y, r) in bubbles) {
    canvas.drawCircle(
      Offset(x, y),
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = alpha(white, 0.55),
    );
  }
  canvas.restore();

  // Glass outline and lip.
  canvas
    ..drawPath(
      flask,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..color = alpha(white, 0.92),
    )
    ..drawRRect(
      RRect.fromLTRBR(182, 92, 250, 110, const Radius.circular(9)),
      Paint()..color = alpha(white, 0.95),
    )
    // Highlights: left arc on the bulb, a stroke on the neck, a glint.
    ..drawArc(
      Rect.fromCircle(center: _bulbCenter, radius: 70),
      math.pi * 0.78,
      math.pi * 0.42,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 9
        ..color = alpha(white, 0.6),
    )
    ..drawLine(
      const Offset(203, 120),
      const Offset(203, 172),
      Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 6
        ..color = alpha(white, 0.5),
    )
    ..drawCircle(
      const Offset(268, 206),
      6,
      Paint()..color = alpha(white, 0.85),
    );

  // Magic sparkles around the neck.
  _drawSparkle(canvas, const Offset(290, 128), 15, TintPalette.gold);
  _drawSparkle(canvas, const Offset(142, 150), 10, white);
  _drawSparkle(canvas, const Offset(312, 186), 8, white);
  canvas.restore();
}

/// Android 13 themed icon: a single-colour silhouette of the flask.
void paintIconMonochrome(Canvas canvas, Size size) {
  canvas
    ..save()
    ..scale(
      size.width / flaskIconDesignSize.width,
      size.height / flaskIconDesignSize.height,
    );
  final ink = Paint()..color = white;
  canvas
    ..drawPath(
      _flaskPath(),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..color = white,
    )
    ..drawRRect(
      RRect.fromLTRBR(182, 90, 250, 112, const Radius.circular(10)),
      ink,
    )
    ..save()
    ..clipPath(
      Path()..addOval(
        Rect.fromCircle(center: _bulbCenter, radius: _liquidRadius - 4),
      ),
    )
    ..drawPath(_band(236, 9, 0.6), ink)
    ..restore()
    ..drawPath(_sparkle(const Offset(290, 128), 16), ink)
    ..restore();
}

/// Square legacy launcher icon and Play Store icon: background plus a
/// larger flask (no mask crops these).
void paintFlaskAppIcon(Canvas canvas, Size size) {
  paintIconBackground(canvas, size);
  const scale = 1.42;
  canvas
    ..save()
    ..translate(size.width / 2, size.height / 2)
    ..scale(scale * size.width / flaskIconDesignSize.width)
    ..translate(-_center.dx, -_center.dy + 6);
  paintIconForeground(canvas, flaskIconDesignSize);
  canvas.restore();
}
