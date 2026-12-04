import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Gives [builder] a slow 0..1..0 pulse for the current level's glow.
/// Under reduced motion the glow holds still at half strength.
class GlowPulse extends StatefulWidget {
  const GlowPulse({required this.builder, super.key});

  final Widget Function(BuildContext context, Animation<double> pulse) builder;

  static const period = Duration(milliseconds: 1400);

  @override
  State<GlowPulse> createState() => _GlowPulseState();
}

class _GlowPulseState extends State<GlowPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: GlowPulse.period,
    value: 0.5,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOut,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reduced motion can flip while the page is open.
    if (GameMotion.reduced(context)) {
      _controller
        ..stop()
        ..value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _curve);
}
