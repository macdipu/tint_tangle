import 'dart:async';

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/feedback/game_feedback_scope.dart';
import 'package:tint_tangle/ui_kit/motion/game_motion.dart';

/// A press handler that may return a Future; the press stays busy until it
/// completes.
typedef GamePressCallback = FutureOr<void> Function();

/// The physical press every kit button shares (§14.2 rules 2 and 3).
///
/// Sinks to [pressedScale] in ~90 ms while held and springs back on release,
/// with a contact shadow that shrinks as the button nears the table. A tap
/// plays the button sfx + light haptic, then calls [onPressed]. If that
/// returns a Future, further taps are ignored until it completes, so a slow
/// ad or purchase can't be triggered twice. A null [onPressed] disables the
/// button: it is desaturated and ignores touches.
class GamePressable extends StatefulWidget {
  const GamePressable({
    required this.onPressed,
    required this.semanticLabel,
    required this.child,
    this.pressedScale = 0.92,
    this.shadow = true,
    super.key,
  });

  final GamePressCallback? onPressed;
  final String semanticLabel;
  final Widget child;
  final double pressedScale;

  /// Paint the contact shadow under [child].
  final bool shadow;

  @override
  State<GamePressable> createState() => _GamePressableState();
}

class _GamePressableState extends State<GamePressable>
    with SingleTickerProviderStateMixin {
  static const _downDuration = Duration(milliseconds: 90);
  static const _upDuration = Duration(milliseconds: 160);

  // Underdamped so the release overshoots a little past full size: springy.
  static const _spring = SpringDescription(
    mass: 1,
    stiffness: 600,
    damping: 18,
  );

  // Luminance grey, slightly darkened, so a disabled button reads as "off"
  // without changing its shape.
  static const _desaturate = ColorFilter.matrix(<double>[
    0.17, 0.57, 0.06, 0, 0, //
    0.17, 0.57, 0.06, 0, 0, //
    0.17, 0.57, 0.06, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);

  // Unbounded so the spring can overshoot below 0 (scale above 1).
  late final AnimationController _press = AnimationController.unbounded(
    vsync: this,
  );
  late Animation<double> _scale = _scaleFor(widget.pressedScale);
  late final Animation<double> _shadowScale = _press.drive(
    Tween<double>(begin: 1, end: 0.8),
  );

  TickerFuture? _down;
  bool _held = false;
  bool _busy = false;

  bool get _enabled => widget.onPressed != null && !_busy;

  Animation<double> _scaleFor(double pressed) =>
      _press.drive(Tween<double>(begin: 1, end: pressed));

  @override
  void didUpdateWidget(GamePressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pressedScale != widget.pressedScale) {
      _scale = _scaleFor(widget.pressedScale);
    }
    if (widget.onPressed == null) {
      _held = false;
      _press.value = 0;
    }
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _onDown(TapDownDetails _) {
    _held = true;
    _down = _press.animateTo(
      1,
      duration: GameMotion.duration(context, _downDuration),
      curve: Curves.easeOut,
    );
  }

  void _onUp(TapUpDetails _) => _release();

  void _release() {
    if (!_held) return;
    _held = false;
    final down = _down;
    // Finish sinking first so even a quick tap shows the full press.
    if (down == null) {
      _springBack();
    } else {
      down.whenCompleteOrCancel(() {
        if (mounted && !_held) _springBack();
      });
    }
  }

  void _springBack() {
    _down = null;
    if (GameMotion.reduced(context)) {
      _press.animateTo(0, duration: GameMotion.duration(context, _upDuration));
      return;
    }
    _press.animateWith(SpringSimulation(_spring, _press.value, 0, 0));
  }

  Future<void> _onTap() async {
    final onPressed = widget.onPressed;
    if (onPressed == null || _busy) return;
    GameFeedbackScope.of(context).tap();
    final result = onPressed();
    if (result is! Future<void>) return;
    setState(() => _busy = true);
    try {
      await result;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = _enabled;
    Widget body = Stack(
      clipBehavior: Clip.none,
      children: [
        if (widget.shadow)
          Positioned.fill(
            child: ScaleTransition(
              scale: _shadowScale,
              alignment: Alignment.bottomCenter,
              child: const CustomPaint(painter: _ContactShadowPainter()),
            ),
          ),
        ScaleTransition(scale: _scale, child: widget.child),
      ],
    );
    if (widget.onPressed == null) {
      body = ColorFiltered(colorFilter: _desaturate, child: body);
    }
    return Semantics(
      button: true,
      enabled: widget.onPressed != null,
      label: widget.semanticLabel,
      onTap: enabled ? () => unawaited(_onTap()) : null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? _onDown : null,
        onTapUp: enabled ? _onUp : null,
        onTapCancel: enabled ? _release : null,
        onTap: enabled ? () => unawaited(_onTap()) : null,
        child: AnimatedOpacity(
          // Busy: dimmed a little, so the player sees the tap was taken.
          opacity: _busy ? 0.7 : 1,
          duration: GameMotion.duration(
            context,
            const Duration(milliseconds: 120),
          ),
          child: body,
        ),
      ),
    );
  }
}

/// Soft oval under the button's lip. Painted once: the press only scales
/// its layer, so paint() never runs during the animation.
class _ContactShadowPainter extends CustomPainter {
  const _ContactShadowPainter();

  static final Paint _paint = Paint()
    ..color = const Color(0x55000000)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawOval(
      Rect.fromLTRB(
        size.width * 0.1,
        size.height * 0.84,
        size.width * 0.9,
        size.height * 0.98,
      ),
      _paint,
    );
  }

  @override
  bool shouldRepaint(_ContactShadowPainter oldDelegate) => false;
}
