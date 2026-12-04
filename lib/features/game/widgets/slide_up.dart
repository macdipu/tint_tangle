import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Slides [child] up from below the screen edge with a small bounce, the
/// same entrance as `showGameSheet`, for sheets that live inside the game
/// page instead of a route.
class SlideUp extends StatefulWidget {
  const SlideUp({required this.child, super.key});

  final Widget child;

  @override
  State<SlideUp> createState() => _SlideUpState();
}

class _SlideUpState extends State<SlideUp> with SingleTickerProviderStateMixin {
  late final AnimationController _slide = AnimationController(
    vsync: this,
    duration: GameSheet.slideDuration,
  );
  late final Animation<Offset> _offset = Tween(
    begin: const Offset(0, 1),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _slide, curve: Curves.easeOutBack));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _slide
      ..duration = GameMotion.duration(context, GameSheet.slideDuration)
      ..forward();
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      SlideTransition(position: _offset, child: widget.child);
}
