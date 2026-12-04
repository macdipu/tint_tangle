import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame_bloc/flame_bloc.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/flame/components/bottle_component.dart';
import 'package:tint_tangle/features/game/flame/effects/tutorial_hand_timeline.dart';

/// Looks up a bottle by index; null while the board is being rebuilt.
typedef BottleLookup = BottleComponent? Function(int index);

/// Pointing hand for the hand-made tutorial levels.
///
/// Taps the source and then the target bottle of the next solution move,
/// looping until the player acts. Hidden during a pour, moves on to the next
/// move afterwards and removes itself when the level is won. It only reads
/// bloc state; taps still go to the bottles underneath.
class TutorialHandComponent extends PositionComponent
    with FlameBlocListenable<LevelBloc, LevelPlayState> {
  TutorialHandComponent({
    required this.bottleAt,
    this.reduceMotion = _never,
    this.solver = const Solver(maxNodes: 30000),
  }) : super(priority: 60, anchor: Anchor.topLeft);

  static bool _never() => false;

  final BottleLookup bottleAt;

  /// Read every frame so the Settings toggle applies live.
  final bool Function() reduceMotion;

  /// Finds the next move. Tutorial boards are tiny, so solving here, on the
  /// UI thread, takes microseconds.
  final Solver solver;

  /// Bottle-body point the fingertip taps, below the mouth (design units).
  static const tapDepth = 300.0;

  /// Hand size relative to the bottle scale.
  static const handScale = 1.5;

  /// The move being shown (follows the bottle the player picked up), or
  /// null when there is nothing to show.
  Move? get move => _move;

  /// Current opacity (0 hidden), for tests.
  double get opacity => _pose.opacity * _shown;

  Move? _move;
  Move? _hint;
  LevelState? _board;
  bool _active = false;
  bool _targetOnly = false;
  double _time = 0;
  double _shown = 0;
  final HandPose _pose = HandPose();

  static final Path _hand = _buildHand();
  static final Path _cuff = Path()
    ..addRRect(RRect.fromLTRBR(-6, 124, 52, 150, const Radius.circular(8)));
  final Paint _skin = Paint()..color = const Color(0xFFFFF6EA);
  final Paint _cuffPaint = Paint()..color = const Color(0xFF9B5CFF);
  final Paint _outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 5
    ..strokeJoin = StrokeJoin.round
    ..color = const Color(0xFF2A1240);
  final Paint _shadow = Paint()
    ..color = const Color(0x55000000)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
  final Paint _ripple = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4;

  /// Fingertip at the origin, hand below and to the right, design units.
  static Path _buildHand() {
    final finger = Path()
      ..addRRect(RRect.fromLTRBR(-13, 0, 13, 84, const Radius.circular(13)));
    final palm = Path()
      ..addRRect(RRect.fromLTRBR(-16, 56, 56, 132, const Radius.circular(24)));
    final knuckles = Path()
      ..addOval(const Rect.fromLTWH(10, 46, 22, 26))
      ..addOval(const Rect.fromLTWH(30, 50, 22, 26));
    final thumb = Path()
      ..addRRect(RRect.fromLTRBR(-34, 72, -2, 98, const Radius.circular(13)));
    var p = Path.combine(PathOperation.union, finger, palm);
    p = Path.combine(PathOperation.union, p, knuckles);
    return Path.combine(PathOperation.union, p, thumb);
  }

  @override
  void onInitialState(LevelPlayState state) => _apply(state);

  @override
  void onNewState(LevelPlayState state) => _apply(state);

  void _apply(LevelPlayState state) {
    if (state.status == LevelStatus.won) {
      removeFromParent();
      return;
    }
    if (!identical(state.board, _board)) {
      _board = state.board;
      _hint = solver.hint(state.board);
      _time = 0;
    }
    final selected = state.selected;
    final next = _hint == null || selected == null || selected == _hint!.from
        ? _hint
        : _moveFrom(state.board, selected);
    if (next != _move) _time = 0;
    _move = next;
    final targetOnly = next != null && selected == next.from;
    if (targetOnly != _targetOnly) _time = 0;
    _targetOnly = targetOnly;
    // A pick-up that leads nowhere: step aside until it is put back.
    _active =
        next != null &&
        state.status == LevelStatus.idle &&
        (selected == null || targetOnly);
  }

  /// A pour from [from] that still leads to a win, so the hand also guides a
  /// player who picked up a different, equally good bottle (level 1 can be
  /// solved from either side).
  Move? _moveFrom(LevelState board, int from) {
    for (final move in PourRules.legalMoves(board)) {
      if (move.from != from) continue;
      final next = PourRules.pour(board, move.from, move.to)!.state;
      if (next.isWon || solver.solve(next).isSolved) return move;
    }
    return null;
  }

  @override
  void update(double dt) {
    super.update(dt);
    // Fade the whole hand in/out quickly when it starts or stops applying.
    final goal = _active ? 1.0 : 0.0;
    _shown += (goal - _shown) * (1 - math.exp(-dt * 14));
    final move = _move;
    if (move == null) return;
    if (_active) _time += dt;

    final reduce = reduceMotion();
    TutorialHandTimeline.write(
      _time,
      _pose,
      targetOnly: _targetOnly,
      reduceMotion: reduce,
    );
    final a = bottleAt(move.from);
    final b = bottleAt(move.to);
    if (a == null || b == null) return;
    final t = _pose.travel;
    final ax = a.position.x;
    final ay = a.position.y + tapDepth * a.restScale;
    final bx = b.position.x;
    final by = b.position.y + tapDepth * b.restScale;
    final s = handScale * b.restScale;
    position.setValues(
      ax + (bx - ax) * t,
      ay + (by - ay) * t + _pose.press * 10 * s,
    );
    scale.setAll(s * (1 - 0.08 * _pose.press));
  }

  @override
  void render(Canvas canvas) {
    final alpha = opacity;
    if (alpha <= 0.01) return;
    if (_pose.press > 0.05) {
      // Tap ripple at the fingertip.
      _ripple.color = Color.fromRGBO(255, 255, 255, 0.7 * alpha * _pose.press);
      canvas.drawCircle(Offset.zero, 14 + 22 * _pose.press, _ripple);
    }
    _skin.color = Color.fromRGBO(255, 246, 234, alpha);
    _cuffPaint.color = Color.fromRGBO(155, 92, 255, alpha);
    _outline.color = Color.fromRGBO(42, 18, 64, alpha);
    _shadow.color = Color.fromRGBO(0, 0, 0, 0.33 * alpha);
    canvas
      ..save()
      // Tilted a little so it reads as a pointing hand, not a finger icon.
      ..rotate(-0.35)
      ..save()
      ..translate(6, 8)
      ..drawPath(_hand, _shadow)
      ..restore()
      ..drawPath(_cuff, _cuffPaint)
      ..drawPath(_cuff, _outline)
      ..drawPath(_hand, _skin)
      ..drawPath(_hand, _outline)
      ..restore();
  }
}
