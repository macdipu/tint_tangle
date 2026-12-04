import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/motion/game_motion.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_art.dart';
import 'package:tint_tangle/ui_kit/theme/game_text_styles.dart';

/// Daily streak: a flickering flame with the day count beside it.
///
/// A zero streak shows a dim, still flame so a broken streak reads at a
/// glance. Flicker stops under reduced motion.
class StreakFlame extends StatefulWidget {
  const StreakFlame({
    required this.days,
    this.label = 'Day streak',
    this.size = 32,
    super.key,
  });

  final int days;

  /// Spoken name; the day count is announced as the value.
  final String label;
  final double size;

  @override
  State<StreakFlame> createState() => _StreakFlameState();
}

class _StreakFlameState extends State<StreakFlame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flicker = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(StreakFlame oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final lit = widget.days > 0 && !GameMotion.reduced(context);
    if (lit && !_flicker.isAnimating) {
      _flicker.repeat();
    } else if (!lit && _flicker.isAnimating) {
      _flicker
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _flicker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lit = widget.days > 0;
    final flame = Image.asset(
      RewardArt.flame,
      width: widget.size,
      height: widget.size,
      excludeFromSemantics: true,
      gaplessPlayback: true,
    );
    return Semantics(
      container: true,
      label: widget.label,
      value: '${widget.days}',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (lit)
              AnimatedBuilder(
                animation: _flicker,
                builder: (context, child) {
                  // Two beating waves read as a living flame, not a pulse.
                  final a = _flicker.value * 2 * math.pi;
                  final wave = math.sin(a) + 0.5 * math.sin(3 * a + 1.3);
                  return Transform.scale(
                    alignment: Alignment.bottomCenter,
                    scaleX: 1 - 0.025 * wave,
                    scaleY: 1 + 0.05 * wave,
                    child: child,
                  );
                },
                child: flame,
              )
            else
              Opacity(opacity: 0.4, child: flame),
            SizedBox(width: widget.size * 0.15),
            Text('${widget.days}', style: GameTextStyles.counter),
          ],
        ),
      ),
    );
  }
}
