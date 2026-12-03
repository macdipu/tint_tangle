import 'dart:ui';

/// Geometry of the bottle art in its own design space (256 x 640).
///
/// Shared by the asset generator (static glass PNGs) and the runtime liquid
/// renderer, so liquid always lines up with the glass.
abstract final class BottleGeometry {
  static const designSize = Size(256, 640);

  static const bodyLeft = 24.0;
  static const bodyRight = 232.0;
  static const bottom = 612.0;
  static const cornerRadius = 46.0;

  static const neckLeft = 84.0;
  static const neckRight = 172.0;
  static const neckTop = 44.0;
  static const shoulderStart = 150.0;
  static const shoulderEnd = 236.0;

  /// Liquid column inside the glass, with [layerCount] layers when full.
  static const liquidLeft = 38.0;
  static const liquidRight = 218.0;
  static const liquidBottom = 594.0;
  static const liquidTop = 234.0;
  static const layerCount = 4;
  static const double layerHeight = (liquidBottom - liquidTop) / layerCount;

  /// Vertical squash of liquid surfaces, which gives the 3D top-down tilt.
  static const surfaceRadiusY = 12.0;

  /// The glass outline: neck, curved shoulders, straight body, round base.
  static Path glassPath() {
    return Path()
      ..moveTo(neckLeft, neckTop)
      ..lineTo(neckLeft, shoulderStart)
      ..cubicTo(
        neckLeft,
        shoulderStart + 52,
        bodyLeft,
        shoulderEnd - 56,
        bodyLeft,
        shoulderEnd,
      )
      ..lineTo(bodyLeft, bottom - cornerRadius)
      ..quadraticBezierTo(bodyLeft, bottom, bodyLeft + cornerRadius, bottom)
      ..lineTo(bodyRight - cornerRadius, bottom)
      ..quadraticBezierTo(bodyRight, bottom, bodyRight, bottom - cornerRadius)
      ..lineTo(bodyRight, shoulderEnd)
      ..cubicTo(
        bodyRight,
        shoulderEnd - 56,
        neckRight,
        shoulderStart + 52,
        neckRight,
        shoulderStart,
      )
      ..lineTo(neckRight, neckTop)
      ..close();
  }
}
