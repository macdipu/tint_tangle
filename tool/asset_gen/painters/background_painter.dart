import 'dart:math' as math;
import 'dart:ui';

import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/core/constants/palette.dart';

import '../art_kit.dart';
import 'background_scenes.dart';

const backgroundDesignSize = Size(1080, 1920);

/// Colors of one shop background. Each theme also paints its own scene props
/// (see background_scenes.dart) around a calm middle band for the bottles.
class BackgroundTheme {
  const BackgroundTheme({
    required this.id,
    required this.top,
    required this.bottom,
    required this.glow,
    required this.bokeh,
  });

  final String id;
  final Color top;
  final Color bottom;
  final Color glow;
  final List<Color> bokeh;
}

const labTheme = BackgroundTheme(
  id: 'lab',
  top: TintPalette.backgroundTop,
  bottom: TintPalette.backgroundBottom,
  glow: TintPalette.backgroundGlow,
  bokeh: [Color(0xFFB57BFF), Color(0xFFFF8FD8), Color(0xFF7BB8FF)],
);

const backgroundThemes = <BackgroundTheme>[
  labTheme,
  BackgroundTheme(
    id: 'forest',
    top: Color(0xFF0F3B2E),
    bottom: Color(0xFF06170F),
    glow: Color(0xFF2FBF71),
    bokeh: [Color(0xFF7BFFB0), Color(0xFFD4FF7B), Color(0xFF7BE0FF)],
  ),
  BackgroundTheme(
    id: 'ocean',
    top: Color(0xFF0B3A66),
    bottom: Color(0xFF041225),
    glow: Color(0xFF2E8FE0),
    bokeh: [Color(0xFF7BD0FF), Color(0xFF7BFFE9), Color(0xFFB57BFF)],
  ),
  BackgroundTheme(
    id: 'sunset',
    top: Color(0xFF6A1F4E),
    bottom: Color(0xFF21081F),
    glow: Color(0xFFFF7A4D),
    bokeh: [Color(0xFFFFB07B), Color(0xFFFF7BB5), Color(0xFFFFE07B)],
  ),
  BackgroundTheme(
    id: 'library',
    top: Color(0xFF1B2147),
    bottom: Color(0xFF0A0B1C),
    glow: Color(0xFFE0B25C),
    bokeh: [Color(0xFFFFE2A0), Color(0xFF9FC3FF), Color(0xFFE0B25C)],
  ),
  BackgroundTheme(
    id: 'cave',
    top: Color(0xFF1A1440),
    bottom: Color(0xFF07061A),
    glow: Color(0xFF4FC8E8),
    bokeh: [Color(0xFF7BE0FF), Color(0xFFB57BFF), Color(0xFF7BFFC8)],
  ),
];

/// Alchemy-lab backdrop: glow, bokeh, stars, moon, vignette.
void paintBackground(
  Canvas canvas,
  Size size, {
  BackgroundTheme theme = labTheme,
}) {
  final w = size.width;
  final h = size.height;
  final rng = SeededRng(2026);

  // Base vertical gradient.
  canvas.drawRect(
    Rect.fromLTWH(0, 0, w, h),
    Paint()
      ..shader = Gradient.linear(Offset.zero, Offset(0, h), [
        theme.top,
        theme.bottom,
      ]),
  );

  // Warm magical glow behind the bottles.
  canvas.drawRect(
    Rect.fromLTWH(0, 0, w, h),
    Paint()
      ..shader = Gradient.radial(
        Offset(w * 0.5, h * 0.52),
        w * 0.95,
        [
          alpha(theme.glow, 0.55),
          alpha(theme.glow, 0.12),
          alpha(theme.glow, 0),
        ],
        const [0, 0.55, 1],
      ),
  );

  switch (theme.id) {
    case 'forest':
      paintForestScene(canvas, size, theme.glow);
    case 'ocean':
      paintOceanScene(canvas, size, theme.glow);
    case 'sunset':
      paintSunsetScene(canvas, size, theme.glow);
    case 'library':
      paintLibraryScene(canvas, size, theme.glow);
    case 'cave':
      paintCaveScene(canvas, size, theme.glow);
    default:
      _paintLabScene(canvas, size, theme, rng);
  }

  // Vignette to focus the eye on the center.
  canvas.drawRect(
    Rect.fromLTWH(0, 0, w, h),
    Paint()
      ..shader = Gradient.radial(
        Offset(w / 2, h * 0.5),
        math.sqrt(w * w + h * h) * 0.55,
        [alpha(black, 0), alpha(black, 0.5)],
        const [0.55, 1],
      ),
  );
}

/// The free lab look: bokeh, stars, sparkles and a crescent moon.
void _paintLabScene(
  Canvas canvas,
  Size size,
  BackgroundTheme theme,
  SeededRng rng,
) {
  final w = size.width;
  final h = size.height;

  // Soft bokeh discs.
  final bokehColors = theme.bokeh;
  for (var i = 0; i < 22; i++) {
    final r = 24 + rng.nextDouble() * 90;
    final c = Offset(rng.nextDouble() * w, rng.nextDouble() * h);
    final color = bokehColors[rng.nextInt(bokehColors.length)];
    canvas
      ..drawCircle(
        c,
        r,
        Paint()
          ..color = alpha(color, 0.035 + rng.nextDouble() * 0.04)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      )
      ..drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = alpha(color, 0.05),
      );
  }

  // Tiny stars.
  for (var i = 0; i < 170; i++) {
    final c = Offset(rng.nextDouble() * w, rng.nextDouble() * h);
    final r = 0.8 + rng.nextDouble() * 1.8;
    canvas.drawCircle(
      c,
      r,
      Paint()..color = alpha(white, 0.25 + rng.nextDouble() * 0.6),
    );
  }

  // Sparkle stars with four points.
  for (var i = 0; i < 12; i++) {
    final c = Offset(
      40 + rng.nextDouble() * (w - 80),
      40 + rng.nextDouble() * (h * 0.55),
    );
    _sparkle(
      canvas,
      c,
      9 + rng.nextDouble() * 15,
      i.isEven ? white : const Color(0xFFFFE9A8),
    );
  }

  // Crescent moon, top left.
  const moonCenter = Offset(210, 250);
  canvas.drawCircle(
    moonCenter,
    110,
    Paint()
      ..color = alpha(const Color(0xFFFFE9A8), 0.14)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40),
  );
  final crescent = Path.combine(
    PathOperation.difference,
    Path()..addOval(Rect.fromCircle(center: moonCenter, radius: 62)),
    Path()..addOval(
      Rect.fromCircle(center: moonCenter + const Offset(30, -16), radius: 54),
    ),
  );
  canvas
    ..drawPath(
      crescent,
      Paint()
        ..shader = Gradient.linear(
          moonCenter + const Offset(-60, -60),
          moonCenter + const Offset(40, 60),
          [const Color(0xFFFFF4CC), const Color(0xFFE9C46A)],
        ),
    )
    ..drawPath(
      crescent,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = alpha(white, 0.5),
    );
}

void _sparkle(Canvas canvas, Offset c, double r, Color color) {
  final path = Path()
    ..moveTo(c.dx, c.dy - r)
    ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
    ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
    ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
    ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
    ..close();
  canvas
    ..drawCircle(
      c,
      r * 0.9,
      Paint()
        ..color = alpha(color, 0.18)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.6),
    )
    ..drawPath(path, Paint()..color = alpha(color, 0.9));
}
