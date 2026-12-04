import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Gently bobs [child] up in size and back, forever, to draw the eye to the
/// main action (Next after a win). Still under reduced motion.
class Bouncing extends StatefulWidget {
  const Bouncing({required this.child, this.amount = 0.06, super.key});

  final Widget child;

  /// Extra scale at the top of a bounce.
  final double amount;

  @override
  State<Bouncing> createState() => _BouncingState();
}

class _BouncingState extends State<Bouncing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (GameMotion.reduced(context)) {
      _bounce
        ..stop()
        ..value = 0;
    } else if (!_bounce.isAnimating) {
      _bounce.repeat();
    }
  }

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _bounce,
    builder: (context, child) => Transform.scale(
      scale: 1 + widget.amount * math.sin(math.pi * _bounce.value),
      child: child,
    ),
    child: widget.child,
  );
}
