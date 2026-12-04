import 'package:flutter/widgets.dart';

/// Motion budget for kit widgets.
///
/// Every kit animation asks here first. Motion is reduced when the player
/// turned on Reduce motion in Settings ([GameMotionScope] at the app root)
/// or the platform "remove animations" accessibility flag is set.
abstract final class GameMotion {
  /// True when decorative motion (particles, bobbing, shimmer, count-ups)
  /// should be cut and pops shortened. Feedback (sound, haptics) stays.
  static bool reduced(BuildContext context) =>
      GameMotionScope.reducedOf(context) ||
      (MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  /// [normal] or a short version of it when motion is reduced.
  static Duration duration(BuildContext context, Duration normal) =>
      reduced(context) ? normal * 0.3 : normal;
}

/// Carries the player's Reduce motion setting down the tree.
class GameMotionScope extends InheritedWidget {
  const GameMotionScope({
    required this.reduceMotion,
    required super.child,
    super.key,
  });

  final bool reduceMotion;

  static bool reducedOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<GameMotionScope>()
          ?.reduceMotion ??
      false;

  @override
  bool updateShouldNotify(GameMotionScope oldWidget) =>
      reduceMotion != oldWidget.reduceMotion;
}
