import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/motion/game_motion.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_kind.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_target.dart';
import 'package:tint_tangle/ui_kit/theme/game_colors.dart';
import 'package:tint_tangle/ui_kit/theme/game_text_styles.dart';

/// Icon + outlined number in a small capsule. Counts up and pulses when the
/// value changes; `CoinCounter` and `StarCounter` are the named versions.
///
/// It registers a [RewardTarget] so `RewardBurst` can fly rewards into its
/// icon. Pass [target] to own that object (for example to aim a burst at a
/// specific counter); otherwise the counter makes and disposes its own.
///
/// Semantics announce [value], never the in-between numbers of a count-up.
class RewardCounter extends StatefulWidget {
  const RewardCounter({
    required this.kind,
    required this.value,
    required this.label,
    this.target,
    this.iconSize = 32,
    super.key,
  });

  final RewardKind kind;
  final int value;

  /// Spoken name, e.g. "Coins". The value is announced after it.
  final String label;
  final RewardTarget? target;
  final double iconSize;

  @override
  State<RewardCounter> createState() => _RewardCounterState();
}

class _RewardCounterState extends State<RewardCounter>
    with TickerProviderStateMixin {
  static const _pulseDuration = Duration(milliseconds: 280);

  late final AnimationController _count = AnimationController(vsync: this);
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: _pulseDuration,
  );
  late final Animation<double> _countCurve = CurvedAnimation(
    parent: _count,
    curve: Curves.easeOutCubic,
  );

  RewardTarget? _ownTarget;
  late RewardTarget _target;
  late int _from;
  late int _to;

  /// Lowest number shown while a burst holds coins back, so a burst started
  /// before the balance updates never makes the counter dip.
  int? _holdFloor;
  bool _reduced = false;

  @override
  void initState() {
    super.initState();
    _from = _to = widget.value;
    _attach(widget.target);
  }

  void _attach(RewardTarget? given) {
    _target = given ?? (_ownTarget = RewardTarget(widget.kind));
    _target
      ..addListener(_retarget)
      ..register();
  }

  void _detach() {
    _target
      ..removeListener(_retarget)
      ..unregister();
    _ownTarget?.dispose();
    _ownTarget = null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = GameMotion.reduced(context);
  }

  @override
  void didUpdateWidget(RewardCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.target != widget.target ||
        (widget.target == null && oldWidget.kind != widget.kind)) {
      _detach();
      _attach(widget.target);
    }
    if (oldWidget.value != widget.value) _retarget();
  }

  int get _shown => lerpDouble(_from, _to, _countCurve.value)!.round();

  int _goal() {
    final pending = _target.isDisposed ? 0 : _target.pending;
    if (pending == 0) {
      _holdFloor = null;
      return widget.value;
    }
    final floor = _holdFloor ??= _shown;
    return math.max(widget.value - pending, floor);
  }

  void _retarget() {
    if (!mounted) return;
    final goal = _goal();
    if (goal == _to) return;
    final rising = goal > _to;
    setState(() {
      if (_reduced) {
        _from = _to = goal;
        _count.value = 1;
        return;
      }
      _from = _shown;
      _to = goal;
      final steps = (goal - _from).abs();
      _count
        ..duration = Duration(milliseconds: (240 + steps * 30).clamp(240, 900))
        ..forward(from: 0);
    });
    if (rising && !_reduced) _pulse.forward(from: 0);
  }

  @override
  void dispose() {
    _detach();
    _count.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final iconSize = widget.iconSize;
    return Semantics(
      container: true,
      liveRegion: true,
      label: widget.label,
      value: '${widget.value}',
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) => Transform.scale(
            // One soft bump: up to 1.15 and back.
            scale: 1 + 0.15 * math.sin(math.pi * _pulse.value),
            child: child,
          ),
          child: Container(
            padding: EdgeInsets.fromLTRB(3, 3, iconSize * 0.45, 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(iconSize),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF45207A), Color(0xFF1E0838)],
              ),
              border: Border.all(color: GameColors.brass, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: GameColors.shadow,
                  offset: Offset(1, 3),
                  blurRadius: 3,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  key: _target.anchorKey,
                  dimension: iconSize,
                  child: Image.asset(
                    widget.kind.asset,
                    excludeFromSemantics: true,
                    gaplessPlayback: true,
                  ),
                ),
                SizedBox(width: iconSize * 0.2),
                AnimatedBuilder(
                  animation: _countCurve,
                  builder: (context, _) =>
                      Text('$_shown', style: GameTextStyles.counter),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
