import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/motion/game_motion.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_backdrop.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_panel.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_panel_style.dart';
import 'package:tint_tangle/ui_kit/surfaces/surface_close_button.dart';

/// Slides a [GameSheet] up from the bottom with a small bounce, over a dim
/// + blur. Android back and a tap above it close it when [dismissible].
/// Completes with the value passed to `Navigator.pop`, or null.
Future<T?> showGameSheet<T>(
  BuildContext context, {
  required Widget child,
  String? title,
  GamePanelStyle style = GamePanelStyle.brass,
  bool dismissible = true,
  bool showClose = false,
  String closeLabel = 'Close',
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    barrierLabel: closeLabel,
    barrierColor: const Color(0x00000000),
    transitionDuration: GameMotion.duration(context, GameSheet.slideDuration),
    pageBuilder: (context, animation, secondaryAnimation) => PopScope(
      canPop: dismissible,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: GameSheet(
          title: title,
          style: style,
          showClose: showClose,
          closeLabel: closeLabel,
          child: child,
        ),
      ),
    ),
    transitionBuilder: (context, animation, secondaryAnimation, child) =>
        GameBackdrop(
          animation: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: SlideTransition(
            position: animation.drive(_slide),
            child: child,
          ),
        ),
  );
}

// easeOutBack overshoots a little above the rest position, which reads as
// the panel bouncing into place; the way out is a plain drop.
final Animatable<Offset> _slide = Tween(
  begin: const Offset(0, 1),
  end: Offset.zero,
).chain(CurveTween(curve: Curves.easeOutBack));

/// Panel docked to the bottom of the screen (pause, "Out of moves?").
/// Replaces BottomSheet. Keeps clear of the system gesture bar.
class GameSheet extends StatelessWidget {
  const GameSheet({
    required this.child,
    this.title,
    this.style = GamePanelStyle.brass,
    this.showClose = false,
    this.onClose,
    this.closeLabel = 'Close',
    this.maxWidth = 560,
    super.key,
  });

  final Widget child;
  final String? title;
  final GamePanelStyle style;
  final bool showClose;

  /// Defaults to popping the route the sheet is in.
  final VoidCallback? onClose;
  final String closeLabel;
  final double maxWidth;

  static const slideDuration = Duration(milliseconds: 380);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            GamePanel(
              title: title,
              style: style,
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
              child: SizedBox(width: double.infinity, child: child),
            ),
            if (showClose)
              Positioned(
                top: (title != null ? GamePanel.ribbonOverlap : 0) - 6,
                right: -6,
                child: SurfaceCloseButton(
                  semanticLabel: closeLabel,
                  onPressed: onClose ?? () => Navigator.of(context).pop(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
