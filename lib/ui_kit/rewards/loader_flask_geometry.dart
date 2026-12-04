import 'dart:ui';

/// Shape of the `GameLoader` flask, shared by the asset generator (which
/// paints the glass) and the runtime bubble painter (which must keep its
/// bubbles inside the liquid the generator drew).
abstract final class LoaderFlaskGeometry {
  static const designSize = Size(160, 200);

  static const bulbCenter = Offset(80, 128);
  static const bulbRadius = 56.0;

  /// Neck as a rect; its bottom hides inside the bulb.
  static const neck = Rect.fromLTRB(64, 30, 96, 90);

  /// Lip ring on top of the neck.
  static const lip = Rect.fromLTRB(58, 22, 102, 34);

  /// Glass thickness: liquid sits this far inside the outline.
  static const wall = 5.0;

  /// Liquid surface height in design units.
  static const liquidTop = 104.0;
}
