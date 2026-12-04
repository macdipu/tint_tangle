import 'package:flutter/widgets.dart';

/// Motion budget for kit widgets.
///
/// Every kit animation asks here first, so the Reduce motion setting (M9a)
/// only has to change one place. Until that setting exists, the platform
/// "remove animations" accessibility flag drives it.
abstract final class GameMotion {
  /// True when decorative motion (particles, bobbing, shimmer, count-ups)
  /// should be cut and pops shortened. Feedback (sound, haptics) stays.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [normal] or a short version of it when motion is reduced.
  static Duration duration(BuildContext context, Duration normal) =>
      reduced(context) ? normal * 0.3 : normal;
}
