import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Paints one potion bottle of the reward calendar: a round glass flask
/// lit from the top left, with a cork.
///
/// [glow] (0 to 1) breathes a gold halo behind today's bottle; [open]
/// (0 to 1) pops the cork up and away and fades in a check. Repaints from
/// the animations, so the strip does not rebuild per frame. Paths and paints
/// are made per size and reused; paint() only sets cached values.
class CalendarBottlePainter extends CustomPainter {
  CalendarBottlePainter({
    required this.stamp,
    required Color liquid,
    required this.glow,
    required this.open,
  }) : _liquidColor = stamp == CalendarStamp.upcoming
           ? liquid.withAlpha(80)
           : liquid,
       _dim = stamp == CalendarStamp.upcoming,
       super(repaint: Listenable.merge([glow, open]));

  final CalendarStamp stamp;
  final Animation<double> glow;
  final Animation<double> open;
  final Color _liquidColor;
  final bool _dim;

  static const _steps = 8;
  static final List<Color> _glowShades = [
    for (var i = 0; i <= _steps; i++)
      Color.fromARGB(0xD0 * i ~/ _steps, 0xFF, 0xD8, 0x6B),
  ];
  static final List<Color> _corkShades = [
    for (var i = 0; i <= _steps; i++)
      Color.fromARGB(255 * i ~/ _steps, 0xB9, 0x7F, 0x4A),
  ];
  static final List<Color> _checkShades = [
    for (var i = 0; i <= _steps; i++)
      Color.fromARGB(255 * i ~/ _steps, 0xFF, 0xF3, 0xB0),
  ];

  late final Paint _glow = Paint()
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
  late final Paint _glass = Paint()
    ..color = _dim ? const Color(0x22FFFFFF) : const Color(0x33FFFFFF);
  late final Paint _liquid = Paint()..color = _liquidColor;
  late final Paint _surface = Paint()
    ..color = _dim ? const Color(0x22FFFFFF) : const Color(0x55FFFFFF);
  late final Paint _outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..color = _dim ? const Color(0x66D9C8F5) : const Color(0xE6FFFFFF);
  late final Paint _rim = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.4
    ..color = _dim ? const Color(0x66000000) : GameColors.outline;
  final Paint _shine = Paint()..color = const Color(0x99FFFFFF);
  final Paint _cork = Paint();
  final Paint _check = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Size? _cachedFor;
  late Path _body;
  late Path _checkPath;
  late Rect _liquidRect;
  late Rect _surfaceRect;
  late Rect _shineRect;
  late RRect _corkRect;
  late Offset _glowCenter;
  late double _glowRadius;

  void _layout(Size size) {
    if (_cachedFor == size) return;
    _cachedFor = size;
    // Flask fits the box: about 0.62 as wide as tall.
    final h = math.min(size.height, size.width / 0.62);
    final w = h * 0.62;
    final left = (size.width - w) / 2;
    final top = size.height - h;
    final cx = left + w / 2;
    final r = w / 2;
    final bulbCenter = Offset(cx, top + h - r);
    final neckW = w * 0.38;
    final neckTop = top + h * 0.16;
    final neck = RRect.fromRectAndRadius(
      Rect.fromLTRB(cx - neckW / 2, neckTop, cx + neckW / 2, bulbCenter.dy),
      Radius.circular(neckW * 0.2),
    );
    _body = Path.combine(
      PathOperation.union,
      Path()..addOval(Rect.fromCircle(center: bulbCenter, radius: r)),
      Path()..addRRect(neck),
    );
    final level = bulbCenter.dy - r * (_dim ? 0.1 : 0.45);
    _liquidRect = Rect.fromLTRB(left, level, left + w, top + h);
    _surfaceRect = Rect.fromCenter(
      center: Offset(cx, level),
      width: w * 0.8,
      height: r * 0.22,
    );
    _shineRect = Rect.fromCenter(
      center: bulbCenter.translate(-r * 0.42, -r * 0.3),
      width: r * 0.32,
      height: r * 0.6,
    );
    final corkW = neckW * 1.2;
    _corkRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(cx - corkW / 2, top, cx + corkW / 2, neckTop + h * 0.05),
      Radius.circular(corkW * 0.25),
    );
    _checkPath = Path()
      ..moveTo(cx - r * 0.42, bulbCenter.dy + r * 0.05)
      ..lineTo(cx - r * 0.1, bulbCenter.dy + r * 0.38)
      ..lineTo(cx + r * 0.45, bulbCenter.dy - r * 0.3);
    _glowCenter = bulbCenter.translate(0, -r * 0.2);
    _glowRadius = r * 1.25;
  }

  static int _shade(double t) => (t.clamp(0.0, 1.0) * _steps).round();

  @override
  void paint(Canvas canvas, Size size) {
    _layout(size);
    final glowT = glow.value;
    if (glowT > 0) {
      _glow.color = _glowShades[_shade(glowT)];
      canvas.drawCircle(_glowCenter, _glowRadius, _glow);
    }

    canvas
      ..drawPath(_body, _rim)
      ..drawPath(_body, _glass)
      ..save()
      ..clipPath(_body)
      ..drawRect(_liquidRect, _liquid)
      ..drawOval(_surfaceRect, _surface)
      ..restore()
      ..drawPath(_body, _outline)
      ..drawOval(_shineRect, _shine);

    // The cork lifts, tips over and fades as the bottle opens.
    final openT = open.value;
    final fly = stamp == CalendarStamp.claimed ? openT : 0.0;
    if (fly < 1) {
      _cork.color = _corkShades[_shade(_dim ? 0.55 : 1 - fly)];
      final lift = _corkRect.height * 2.2 * fly;
      final c = _corkRect.center;
      canvas
        ..save()
        ..translate(c.dx + lift * 0.3, c.dy - lift)
        ..rotate(0.9 * fly)
        ..translate(-c.dx, -c.dy)
        ..drawRRect(_corkRect, _cork)
        ..restore();
    }
    if (stamp == CalendarStamp.claimed) {
      _check.color = _checkShades[_shade(openT)];
      canvas.drawPath(_checkPath, _check);
    }
  }

  @override
  bool shouldRepaint(CalendarBottlePainter oldDelegate) =>
      oldDelegate.stamp != stamp ||
      oldDelegate._liquidColor != _liquidColor ||
      oldDelegate.glow != glow ||
      oldDelegate.open != open;
}
