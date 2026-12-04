import 'dart:ui';

/// Shape of the hanging wooden tab sign, shared by the generator that paints
/// `assets/images/kit/tab_sign.png` and the `GameTabs` widget that 9-slices it.
abstract final class TabSignGeometry {
  /// Logical size of the art. The PNG is exported at [exportScale]x.
  static const Size designSize = Size(120, height);

  /// Height of the art, also the height of every sign on screen.
  static const double height = 84;
  static const double exportScale = 3;

  static const String asset = 'assets/images/kit/tab_sign.png';

  /// Ropes hang from the rail at y = 0 down to the nails.
  static const double ropeLeftX = 18;
  static const double ropeRightX = 102;
  static const double nailY = 30;

  /// The plank, without ropes and shadow.
  static const Rect plank = Rect.fromLTRB(4, 18, 114, 76);
  static const double plankRadius = 12;

  /// Stretchable middle: only straight horizontal grain lives here, so the
  /// sign can widen to fit any label without the art looking smeared.
  static const Rect centerSlice = Rect.fromLTRB(36, 40, 84, 58);
}
