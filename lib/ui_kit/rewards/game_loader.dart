import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/motion/game_motion.dart';
import 'package:tint_tangle/ui_kit/rewards/loader_flask_geometry.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_art.dart';
import 'package:tint_tangle/ui_kit/theme/game_text_styles.dart';

/// Bubbling flask for waits (loading, ad on its way), with an optional tip
/// line under it. Bubbles stand still under reduced motion.
class GameLoader extends StatefulWidget {
  const GameLoader({
    this.tip,
    this.label = 'Loading',
    this.width = 96,
    super.key,
  });

  final String? tip;

  /// Spoken while waiting; the tip is read after it.
  final String label;

  /// Flask width; height follows the art's aspect ratio.
  final double width;

  @override
  State<GameLoader> createState() => _GameLoaderState();
}

class _GameLoaderState extends State<GameLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bubbles = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
    // A still frame with bubbles mid-way, so reduced motion still reads as
    // a bubbling flask.
    value: 0.35,
  );
  late final _BubblePainter _painter = _BubblePainter(_bubbles);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (GameMotion.reduced(context)) {
      _bubbles
        ..stop()
        ..value = 0.35;
    } else if (!_bubbles.isAnimating) {
      _bubbles.repeat();
    }
  }

  @override
  void dispose() {
    _bubbles.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const design = LoaderFlaskGeometry.designSize;
    final size = Size(
      widget.width,
      widget.width * design.height / design.width,
    );
    final tip = widget.tip;
    return Semantics(
      container: true,
      liveRegion: true,
      label: tip == null ? widget.label : '${widget.label}. $tip',
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.fromSize(
              size: size,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(RewardArt.flaskBack, gaplessPlayback: true),
                  RepaintBoundary(child: CustomPaint(painter: _painter)),
                  Image.asset(RewardArt.flaskFront, gaplessPlayback: true),
                ],
              ),
            ),
            if (tip != null) ...[
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Text(
                  tip,
                  textAlign: TextAlign.center,
                  style: GameTextStyles.caption,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Rising bubbles inside the flask's liquid. Bubble layout is a fixed
/// table, so frames are deterministic and paint() allocates no Paints.
class _BubblePainter extends CustomPainter {
  _BubblePainter(this._t) : super(repaint: _t);

  final Animation<double> _t;

  final Paint _fill = Paint()..color = const Color(0x66FFFFFF);
  final Paint _rim = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2
    ..color = const Color(0xCCFFFFFF);
  final Paint _shine = Paint()..color = const Color(0xE6FFFFFF);

  // (x offset as a share of the bulb radius, phase, radius, wobble).
  static const _bubbles = <(double, double, double, double)>[
    (-0.45, 0.00, 4.0, 3.0),
    (0.10, 0.18, 5.5, 2.5),
    (0.40, 0.37, 3.5, 3.5),
    (-0.15, 0.52, 3.0, 2.0),
    (0.25, 0.70, 4.5, 3.0),
    (-0.35, 0.86, 3.5, 2.5),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const design = LoaderFlaskGeometry.designSize;
    const c = LoaderFlaskGeometry.bulbCenter;
    const r = LoaderFlaskGeometry.bulbRadius - LoaderFlaskGeometry.wall;
    const top = LoaderFlaskGeometry.liquidTop;
    final bottom = c.dy + r * 0.8;
    canvas
      ..save()
      ..scale(size.width / design.width, size.height / design.height);
    for (final (dx, phase, radius, wobble) in _bubbles) {
      final p = (_t.value + phase) % 1.0;
      final y = bottom - (bottom - top - 4) * p;
      final x = c.dx + dx * r + wobble * math.sin(p * 12 + phase * 20);
      // Grows as it rises, then shrinks into the surface as it pops.
      final grow = p < 0.85 ? 0.6 + 0.4 * p / 0.85 : (1 - p) / 0.15;
      final br = radius * grow;
      final center = Offset(x, y);
      canvas
        ..drawCircle(center, br, _fill)
        ..drawCircle(center, br, _rim)
        ..drawCircle(
          center.translate(-br * 0.35, -br * 0.35),
          br * 0.3,
          _shine,
        );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BubblePainter oldDelegate) => oldDelegate._t != _t;
}
