import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/feedback/game_feedback_scope.dart';
import 'package:tint_tangle/ui_kit/motion/game_motion.dart';
import 'package:tint_tangle/ui_kit/surfaces/surface_art.dart';

/// Round red X that closes a popup or sheet. Kept inside surfaces so the
/// popups do not depend on the buttons group.
class SurfaceCloseButton extends StatefulWidget {
  const SurfaceCloseButton({
    required this.onPressed,
    this.semanticLabel = 'Close',
    this.size = SurfaceArt.closeButtonSize,
    super.key,
  });

  final VoidCallback onPressed;
  final String semanticLabel;
  final double size;

  @override
  State<SurfaceCloseButton> createState() => _SurfaceCloseButtonState();
}

class _SurfaceCloseButtonState extends State<SurfaceCloseButton> {
  bool _down = false;

  void _setDown(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      excludeSemantics: true,
      onTap: _tap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setDown(true),
        onTapCancel: () => _setDown(false),
        onTapUp: (_) => _setDown(false),
        onTap: _tap,
        child: AnimatedScale(
          scale: _down ? 0.92 : 1,
          duration: GameMotion.duration(
            context,
            const Duration(milliseconds: 90),
          ),
          child: Image.asset(
            SurfaceArt.closeButton,
            width: widget.size,
            height: widget.size,
          ),
        ),
      ),
    );
  }

  void _tap() {
    GameFeedbackScope.of(context).tap();
    widget.onPressed();
  }
}
