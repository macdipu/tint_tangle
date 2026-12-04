import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Floats [child] gently up and down (§14.2 rule 5: the world stays alive).
/// Still under reduced motion.
class MenuBob extends StatefulWidget {
  const MenuBob({
    required this.child,
    this.amplitude = 6,
    this.period = const Duration(milliseconds: 2400),
    super.key,
  });

  final Widget child;

  /// Peak travel in logical pixels, up and down.
  final double amplitude;
  final Duration period;

  @override
  State<MenuBob> createState() => _MenuBobState();
}

class _MenuBobState extends State<MenuBob> with SingleTickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: widget.period,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = GameMotion.reduced(context);
    if (still && _bob.isAnimating) {
      _bob
        ..stop()
        ..value = 0;
    } else if (!still && !_bob.isAnimating) {
      _bob.repeat();
    }
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _bob,
      builder: (context, child) => Transform.translate(
        offset: Offset(
          0,
          -widget.amplitude * math.sin(_bob.value * 2 * math.pi),
        ),
        child: child,
      ),
      child: widget.child,
    );
  }
}
