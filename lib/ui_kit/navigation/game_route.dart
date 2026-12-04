import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/core/constants/palette.dart';

/// Screen change: the old screen sinks into dark lab purple, then the new one
/// rises out of it. Replaces the Material slide (§14.2 rule 4) so moving
/// between screens feels like one game world, not an app stack.
class GameTransitionPage<T> extends CustomTransitionPage<T> {
  const GameTransitionPage({
    required super.child,
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
  }) : super(
         transitionDuration: duration,
         reverseTransitionDuration: duration,
         transitionsBuilder: _build,
       );

  static const duration = Duration(milliseconds: 300);

  /// The colour both screens fade through.
  static const Color veilColor = TintPalette.backgroundBottom;

  // First half: the veil fades in over the old screen, which the navigator
  // keeps painting until this route finishes animating. Second half: the new
  // screen fades in over the veil. A pop plays the same thing backwards.
  static final Animatable<double> _veilIn = CurveTween(
    curve: const Interval(0, 0.5, curve: Curves.easeIn),
  );
  static final Animatable<double> _childIn = CurveTween(
    curve: const Interval(0.5, 1, curve: Curves.easeOut),
  );

  static Widget _build(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => Stack(
    fit: StackFit.expand,
    children: [
      FadeTransition(
        opacity: animation.drive(_veilIn),
        child: const ColoredBox(color: veilColor),
      ),
      FadeTransition(opacity: animation.drive(_childIn), child: child),
    ],
  );
}

/// Popup route: a plain fade over the dimmed, still visible screen. The popup
/// widget itself does the pop-in scale (G1 `GamePopup`).
class GamePopupPage<T> extends CustomTransitionPage<T> {
  const GamePopupPage({
    required super.child,
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
    super.barrierDismissible = true,
    super.barrierLabel = 'Close',
    super.barrierColor = const Color(0x99000000),
  }) : super(
         opaque: false,
         transitionDuration: const Duration(milliseconds: 200),
         reverseTransitionDuration: const Duration(milliseconds: 150),
         transitionsBuilder: _build,
       );

  static Widget _build(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FadeTransition(
    opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
    child: child,
  );
}

/// Shorthand for `pageBuilder:` so each route body stays one line. The page
/// key must come from go_router's state for its page diffing to work.
GameTransitionPage<void> gamePage(GoRouterState state, Widget child) =>
    GameTransitionPage<void>(
      key: state.pageKey,
      name: state.name,
      child: child,
    );
