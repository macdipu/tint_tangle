import 'package:flutter/widgets.dart';

/// White outlined chevron for the back button, drawn at runtime so it stays
/// crisp at any size.
class BackChevronPainter extends CustomPainter {
  const BackChevronPainter();

  static final Paint _outline = Paint()
    ..color = const Color(0xFF1E0838)
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  static final Paint _fill = Paint()
    ..color = const Color(0xFFFFFFFF)
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final path = Path()
      ..moveTo(w * 0.60, w * 0.26)
      ..lineTo(w * 0.36, w * 0.50)
      ..lineTo(w * 0.60, w * 0.74);
    _outline.strokeWidth = w * 0.20;
    _fill.strokeWidth = w * 0.12;
    canvas
      ..drawPath(path, _outline)
      ..drawPath(path, _fill);
  }

  @override
  bool shouldRepaint(BackChevronPainter oldDelegate) => false;
}
