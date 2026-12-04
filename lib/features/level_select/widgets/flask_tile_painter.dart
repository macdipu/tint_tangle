import 'package:flutter/widgets.dart';
import 'package:tint_tangle/features/level_select/widgets/flask_geometry.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Draws one level as a round-bottom potion flask: filled with [liquid]
/// when the level is done, empty glass when open, corked and dim when
/// locked. Bosses get a crown; the current level a pulsing glow driven by
/// [glow] (0..1).
///
/// Paths, shaders and blur paints depend only on the size, so they are
/// built on the first paint and reused; paint() itself allocates nothing.
class FlaskTilePainter extends CustomPainter {
  FlaskTilePainter({
    required this.liquid,
    required this.locked,
    required this.boss,
    this.glow,
  }) : super(repaint: glow) {
    if (liquid != null) _liquid.color = liquid!;
    _glass.color = locked ? _lockedGlass : _openGlass;
    _outline.color = locked
        ? _lockedOutline
        : (glow == null ? _openOutline : GameColors.gold);
  }

  /// Potion colour, or null for an empty flask.
  final Color? liquid;
  final bool locked;
  final bool boss;

  /// Pulse phase for the current level; null means no glow.
  final Animation<double>? glow;

  static const _openGlass = Color(0x40E8DDFF);
  static const _lockedGlass = Color(0x8C1E0838);
  static const _openOutline = Color(0xE6FFFFFF);
  static const _lockedOutline = Color(0x669C86C2);
  static const _highlightColor = Color(0xB3FFFFFF);
  static const _corkLight = Color(0xFFC08850);
  static const _corkDark = Color(0xFF6E4220);
  static const _shadowColor = Color(0x59000000);
  static const _glowColor = Color(0xF2FFD54A);

  final Paint _liquid = Paint();
  final Paint _glass = Paint();
  final Paint _outline = Paint()..style = PaintingStyle.stroke;
  final Paint _highlight = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..color = _highlightColor;
  final Paint _shadow = Paint()..color = _shadowColor;
  final Paint _cork = Paint();
  final Paint _crown = Paint();
  final Paint _crownEdge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..color = GameColors.outline;
  final Paint _glow = Paint()..color = _glowColor;
  final Paint _surface = Paint()..color = const Color(0x55FFFFFF);

  Size? _cachedSize;
  late FlaskGeometry _g;
  late Path _body;
  late Path _crownPath;
  late Rect _liquidRect;
  late Rect _surfaceRect;
  late Rect _highlightArc;
  late Rect _shadowRect;
  late RRect _corkRRect;
  late RRect _lipRRect;

  void _build(Size size) {
    _cachedSize = size;
    final g = _g = FlaskGeometry(size, boss: boss);
    final r = g.bodyRadius;
    final c = g.bodyCenter;
    _body = Path.combine(
      PathOperation.union,
      Path()..addOval(g.bodyRect),
      Path()..addRRect(
        RRect.fromRectAndRadius(g.neck, Radius.circular(g.neck.width * 0.2)),
      ),
    );
    final level = c.dy - r * 0.3;
    _liquidRect = Rect.fromLTRB(c.dx - r, level, c.dx + r, c.dy + r);
    final halfChord = r * 0.95;
    _surfaceRect = Rect.fromCenter(
      center: Offset(c.dx, level),
      width: halfChord * 2,
      height: r * 0.22,
    );
    _highlightArc = Rect.fromCircle(center: c, radius: r * 0.72);
    _shadowRect = Rect.fromCenter(
      center: Offset(c.dx + r * 0.08, c.dy + r * 0.98),
      width: r * 1.7,
      height: r * 0.28,
    );
    _lipRRect = RRect.fromRectAndRadius(
      g.lip,
      Radius.circular(g.lip.height / 2),
    );
    _corkRRect = RRect.fromRectAndRadius(
      g.cork,
      Radius.circular(g.cork.width * 0.25),
    );
    _outline.strokeWidth = (r * 0.09).clamp(1.5, 3.5);
    _highlight.strokeWidth = r * 0.12;
    _cork.shader = const LinearGradient(colors: [_corkLight, _corkDark])
        .createShader(g.cork);
    _glow.maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.45);
    _crownPath = _makeCrown(size, g);
    _crown.shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [GameColors.gold, GameColors.goldDark],
    ).createShader(Offset.zero & Size(size.width, g.crownHeight + 1));
    _crownEdge.strokeWidth = (r * 0.07).clamp(1.2, 2.5);
  }

  static Path _makeCrown(Size size, FlaskGeometry g) {
    final h = g.crownHeight;
    if (h <= 0) return Path();
    final w = g.bodyRadius * 1.1;
    final left = size.width / 2 - w / 2;
    final top = h * 0.1;
    final bottom = h * 0.95;
    return Path()
      ..moveTo(left, bottom)
      ..lineTo(left, top + h * 0.25)
      ..lineTo(left + w * 0.25, top + h * 0.55)
      ..lineTo(left + w * 0.5, top)
      ..lineTo(left + w * 0.75, top + h * 0.55)
      ..lineTo(left + w, top + h * 0.25)
      ..lineTo(left + w, bottom)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size != _cachedSize) _build(size);
    final g = _g;
    final c = g.bodyCenter;
    final r = g.bodyRadius;

    final glow = this.glow;
    if (glow != null) {
      canvas.drawCircle(c, r * (1.15 + 0.3 * glow.value), _glow);
    }
    canvas
      ..drawOval(_shadowRect, _shadow)
      ..drawPath(_body, _glass);

    if (liquid != null) {
      canvas
        ..save()
        ..clipPath(_body)
        ..drawRect(_liquidRect, _liquid)
        ..drawOval(_surfaceRect, _surface)
        ..restore();
    }
    canvas.drawPath(_body, _outline);
    // Light from the top-left (style guide): a short arc on that side.
    if (!locked) canvas.drawArc(_highlightArc, 3.5, 0.9, false, _highlight);

    canvas.drawRRect(_lipRRect, _outline);
    if (locked) canvas.drawRRect(_corkRRect, _cork);

    if (boss) {
      canvas
        ..drawPath(_crownPath, _crown)
        ..drawPath(_crownPath, _crownEdge);
    }
  }

  @override
  bool shouldRepaint(FlaskTilePainter old) =>
      old.liquid != liquid ||
      old.locked != locked ||
      old.boss != boss ||
      old.glow != glow;
}
