import 'dart:ui';

import '../art_kit.dart';

/// Design size of the in-game kit icons, matching the icon set in
/// assets/images/icons so they sit the same way on a round button.
const kitGameIconDesignSize = Size(128, 128);

// Deep plum instead of black: the outline reads as an edge on the purple
// button rather than a hole.
const _outline = Color(0xFF2A0F45);
const _shade = Color(0x40B9A2E0);

const _barWidth = 26.0;
const _barTop = 30.0;
const _barHeight = 68.0;
const _barLefts = [33.0, 69.0];

RRect _bar(double left) => RRect.fromRectAndRadius(
  Rect.fromLTWH(left, _barTop, _barWidth, _barHeight),
  const Radius.circular(9),
);

/// Pause glyph: two rounded white bars with a dark outline and the same
/// soft drop shadow as the other button icons. Lit from the top-left, so a
/// faint shade runs down each bar's right edge.
void paintPauseIcon(Canvas canvas, Size size) {
  final bars = Path();
  for (final left in _barLefts) {
    bars.addRRect(_bar(left));
  }
  drawShadow(canvas, bars, blur: 3, opacity: 0.35, offset: const Offset(0, 4));
  canvas
    ..drawPath(
      bars,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeJoin = StrokeJoin.round
        ..color = alpha(_outline, 0.8),
    )
    ..drawPath(bars, Paint()..color = white);
  final shade = Paint()..color = _shade;
  for (final left in _barLefts) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left + _barWidth - 8, _barTop + 8, 4, _barHeight - 16),
        const Radius.circular(2),
      ),
      shade,
    );
  }
}
