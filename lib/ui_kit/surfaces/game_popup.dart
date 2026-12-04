import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/motion/game_motion.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_backdrop.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_panel.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_panel_style.dart';
import 'package:tint_tangle/ui_kit/surfaces/surface_close_button.dart';

/// Shows a [GamePopup] over the current screen: dim + blur behind, pop-in,
/// close X. Android back and a tap outside close it when [dismissible].
/// Completes with the value passed to `Navigator.pop`, or null when closed.
///
/// Uses a pageless route on the root navigator: go_router keeps it on top
/// of the current page and pops it first on back.
Future<T?> showGamePopup<T>(
  BuildContext context, {
  required Widget child,
  String? title,
  GamePanelStyle style = GamePanelStyle.brass,
  bool dismissible = true,
  bool? showClose,
  String closeLabel = 'Close',
  double maxWidth = GamePopup.defaultMaxWidth,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    barrierLabel: closeLabel,
    // GameBackdrop draws the dim with the blur; the barrier only takes taps.
    barrierColor: const Color(0x00000000),
    transitionDuration: GameMotion.duration(
      context,
      const Duration(milliseconds: 200),
    ),
    pageBuilder: (context, animation, secondaryAnimation) => PopScope(
      canPop: dismissible,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: GamePopup(
              title: title,
              style: style,
              showClose: showClose ?? dismissible,
              closeLabel: closeLabel,
              maxWidth: maxWidth,
              child: child,
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (context, animation, secondaryAnimation, child) =>
        GameBackdrop(
          animation: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: FadeTransition(opacity: animation, child: child),
        ),
  );
}

/// Popup body: a [GamePanel] with a ribbon title and a close X that pops in
/// (scale 0.8 → 1.05 → 1.0) when it appears. Replaces AlertDialog.
///
/// Usually opened with [showGamePopup]; it also works as the child of a
/// `GamePopupPage` route, which only fades.
class GamePopup extends StatefulWidget {
  const GamePopup({
    required this.child,
    this.title,
    this.style = GamePanelStyle.brass,
    this.showClose = true,
    this.onClose,
    this.closeLabel = 'Close',
    this.maxWidth = defaultMaxWidth,
    super.key,
  });

  final Widget child;
  final String? title;
  final GamePanelStyle style;
  final bool showClose;

  /// Defaults to popping the route the popup is in.
  final VoidCallback? onClose;
  final String closeLabel;
  final double maxWidth;

  static const double defaultMaxWidth = 360;
  static const popDuration = Duration(milliseconds: 250);

  @override
  State<GamePopup> createState() => _GamePopupState();
}

class _GamePopupState extends State<GamePopup>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: GamePopup.popDuration,
  );

  static final Animatable<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 0.8,
        end: 1.05,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 60,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1.05,
        end: 1,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 40,
    ),
  ]);

  late final Animation<double> _scaleAnim = _pop.drive(_scale);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // MediaQuery (reduce motion) is only readable once dependencies exist.
    if (!_started) {
      _started = true;
      _pop
        ..duration = GameMotion.duration(context, GamePopup.popDuration)
        ..forward();
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasTitle = widget.title != null;
    return ScaleTransition(
      scale: _scaleAnim,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.maxWidth),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            GamePanel(
              title: widget.title,
              style: widget.style,
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
              child: widget.child,
            ),
            if (widget.showClose)
              Positioned(
                // Sits on the frame's top-right corner, below the ribbon.
                top: (hasTitle ? GamePanel.ribbonOverlap : 0) - 6,
                right: -6,
                child: SurfaceCloseButton(
                  semanticLabel: widget.closeLabel,
                  onPressed:
                      widget.onClose ?? () => Navigator.of(context).pop(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
