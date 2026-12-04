import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame_bloc/flame_bloc.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/flame/components/tutorial_hand_component.dart';

/// Gold arc arrow from the hinted source bottle to its target, over the
/// bottle mouths. Both hinted bottles glow alike, so without it the player
/// cannot tell which way to pour.
///
/// Bobs gently (held still with reduce motion), fades in and out with the hint,
/// and only reads bloc state: taps still reach the bottles.
class HintArrowComponent extends PositionComponent
    with FlameBlocListenable<LevelBloc, LevelPlayState> {
  HintArrowComponent({
    required this.bottleAt,
    this.reduceMotion = _never,
    this.ceiling = _none,
  }) : super(priority: 55);

  static bool _never() => false;
  static double? _none() => null;

  final BottleLookup bottleAt;

  /// Read every frame so the Settings toggle applies live.
  final bool Function() reduceMotion;

  /// Highest y the arrow may reach (the HUD's bottom edge), or null.
  final double? Function() ceiling;

  /// Gap above the mouths where the arrow starts and ends (design units).
  static const mouthGap = 24.0;

  /// Bob height (design units) and speed (radians per second).
  static const bobDesign = 14.0;
  static const bobSpeed = 4.0;

  /// The move shown, or null.
  Move? get move => _move;

  /// Current opacity (0 hidden), for tests.
  double get opacity => _shown;

  Move? _move;
  double _shown = 0;
  double _time = 0;

  // Cached geometry, rebuilt only when an end point moves.
  final Path _path = Path();
  final Path _head = Path();
  double _ax = double.nan;
  double _ay = 0;
  double _bx = 0;
  double _by = 0;
  double _s = 1;

  final Paint _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final Paint _outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final Paint _headFill = Paint();
  final Paint _headOutline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round;

  @override
  void onInitialState(LevelPlayState state) => _apply(state);

  @override
  void onNewState(LevelPlayState state) => _apply(state);

  void _apply(LevelPlayState state) {
    final hint = state.status == LevelStatus.idle ? state.hint : null;
    if (hint != null && hint != _move) _time = 0;
    // Keep the last move while fading out.
    if (hint != null) _move = hint;
    _active = hint != null;
  }

  bool _active = false;

  @override
  void update(double dt) {
    super.update(dt);
    final goal = _active ? 1.0 : 0.0;
    _shown += (goal - _shown) * (1 - math.exp(-dt * 12));
    if (_shown < 0.01 && !_active) {
      _shown = 0;
      return;
    }
    _time += dt;
    final move = _move;
    if (move == null) return;
    final a = bottleAt(move.from);
    final b = bottleAt(move.to);
    if (a == null || b == null) return;
    final s = math.min(a.restScale, b.restScale);
    final ax = a.restMouth.dx;
    final ay = a.restMouth.dy - mouthGap * a.restScale;
    final bx = b.restMouth.dx;
    final by = b.restMouth.dy - mouthGap * b.restScale;
    if (ax != _ax || ay != _ay || bx != _bx || by != _by || s != _s) {
      _ax = ax;
      _ay = ay;
      _bx = bx;
      _by = by;
      _s = s;
      _rebuild();
    }
    final bob = reduceMotion() ? 0.0 : math.sin(_time * bobSpeed);
    position.setValues(0, -bobDesign * s * (0.5 + 0.5 * bob));
  }

  void _rebuild() {
    final dist = (_bx - _ax).abs() + (_by - _ay).abs();
    final top = math.min(_ay, _by);
    // Rise from the source, drop into the target: control points straight
    // above each end, so the head points down into the mouth. A cubic like
    // this peaks at 3/4 of the lift; keep that (and the bob) under the HUD.
    var lift = math.max(70 * _s, 0.35 * dist);
    final ceiling = this.ceiling();
    if (ceiling != null) {
      final room = (top - bobDesign * _s - ceiling) / 0.75;
      lift = math.max(30 * _s, math.min(lift, room));
    }
    final headLen = 44 * _s;
    // Stop the line inside the head so its round cap never shows.
    _path
      ..reset()
      ..moveTo(_ax, _ay)
      ..cubicTo(_ax, top - lift, _bx, top - lift, _bx, _by - headLen * 0.6);
    final half = headLen * 0.6;
    _head
      ..reset()
      ..moveTo(_bx, _by)
      ..lineTo(_bx - half, _by - headLen)
      ..lineTo(_bx + half, _by - headLen)
      ..close();
    _stroke.strokeWidth = 14 * _s;
    _outline.strokeWidth = 24 * _s;
    _headOutline.strokeWidth = 10 * _s;
  }

  @override
  void render(Canvas canvas) {
    if (_shown <= 0.01 || _ax.isNaN) return;
    final pulse = reduceMotion() ? 1.0 : 0.85 + 0.15 * math.sin(_time * 6);
    final alpha = _shown;
    _outline.color = Color.fromRGBO(58, 24, 70, 0.9 * alpha);
    _stroke.color = Color.fromRGBO(255, 214, 92, alpha * pulse);
    _headOutline.color = _outline.color;
    _headFill.color = _stroke.color;
    canvas
      ..drawPath(_path, _outline)
      ..drawPath(_head, _headOutline)
      ..drawPath(_path, _stroke)
      ..drawPath(_head, _headFill);
  }
}
