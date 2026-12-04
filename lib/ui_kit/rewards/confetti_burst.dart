import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/motion/game_motion.dart';

/// One shower of paper confetti over its whole area, played once when
/// mounted (a level win). Never takes taps.
///
/// Pieces are generated once from [seed]; each frame only maps time to
/// positions, so painting allocates nothing. Draws nothing when motion is
/// reduced.
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({
    this.colors = defaultColors,
    this.count = 70,
    this.seed = 7,
    super.key,
  });

  /// Bright kit colours that read on the purple lab and the dark scrim.
  static const defaultColors = [
    Color(0xFFFFD45C),
    Color(0xFFFF5D73),
    Color(0xFF4FD1FF),
    Color(0xFF6BE38A),
    Color(0xFFB98CFF),
    Color(0xFFFFFFFF),
  ];

  static const duration = Duration(milliseconds: 2800);

  final List<Color> colors;
  final int count;
  final int seed;

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
    vsync: this,
    duration: ConfettiBurst.duration,
  );
  late final _Pieces _pieces = _Pieces(
    widget.count,
    widget.colors,
    math.Random(widget.seed),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started && !GameMotion.reduced(context)) {
      _started = true;
      _t.forward();
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (GameMotion.reduced(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(_t, _pieces),
        ),
      ),
    );
  }
}

/// Start state of every piece, in fractions of the area and seconds.
class _Pieces {
  _Pieces(this.count, List<Color> colors, math.Random r)
    : x = List.generate(count, (_) => r.nextDouble()),
      y = List.generate(count, (_) => -0.05 - 0.35 * r.nextDouble()),
      fall = List.generate(count, (_) => 0.32 + 0.22 * r.nextDouble()),
      sway = List.generate(count, (_) => 0.01 + 0.03 * r.nextDouble()),
      swaySpeed = List.generate(count, (_) => 2 + 3 * r.nextDouble()),
      phase = List.generate(count, (_) => r.nextDouble() * math.pi * 2),
      spin = List.generate(count, (_) => (r.nextDouble() - 0.5) * 12),
      width = List.generate(count, (_) => 6 + 5 * r.nextDouble()),
      color = List.generate(count, (i) => colors[i % colors.length]);

  final int count;
  final List<double> x;
  final List<double> y;
  final List<double> fall;
  final List<double> sway;
  final List<double> swaySpeed;
  final List<double> phase;
  final List<double> spin;
  final List<double> width;
  final List<Color> color;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t, this.pieces) : super(repaint: t);

  final Animation<double> t;
  final _Pieces pieces;
  final Paint _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    final p = t.value;
    if (p <= 0 || p >= 1) return;
    final secs = p * ConfettiBurst.duration.inMilliseconds / 1000;
    // Fade out over the last quarter.
    final alpha = p < 0.75 ? 1.0 : (1 - p) / 0.25;
    final w = size.width;
    final h = size.height;
    for (var i = 0; i < pieces.count; i++) {
      final y = (pieces.y[i] + pieces.fall[i] * secs) * h;
      if (y > h + 20) continue;
      final wobble = math.sin(pieces.phase[i] + pieces.swaySpeed[i] * secs);
      final x = (pieces.x[i] + pieces.sway[i] * wobble) * w;
      final pw = pieces.width[i];
      // A flat paper strip tumbling: its height shrinks and grows.
      final ph = pw * 0.5 * (0.35 + 0.65 * wobble.abs());
      _paint.color = pieces.color[i].withValues(alpha: alpha);
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(pieces.phase[i] + pieces.spin[i] * secs)
        ..drawRect(Rect.fromLTWH(-pw / 2, -ph / 2, pw, ph), _paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) =>
      old.pieces != pieces || old.t != t;
}
