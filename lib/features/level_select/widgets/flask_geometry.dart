import 'dart:math' as math;
import 'dart:ui';

/// Where the parts of a level flask sit inside a box of [size]. Shared by
/// the painter and the tile, so the level number lands on the round body.
class FlaskGeometry {
  factory FlaskGeometry(Size size, {required bool boss}) {
    final crown = boss ? size.height * 0.2 : 0.0;
    final top = crown;
    final h = size.height - crown;
    // Bosses use almost the whole column; normal jars leave a margin.
    final maxWidth = size.width * (boss ? 0.98 : 0.8);
    final width = math.min(maxWidth, h * 0.82);
    final r = width / 2 * 0.95;
    final center = Offset(size.width / 2, top + h - r - h * 0.04);
    final neckWidth = r * 0.62;
    final neckTop = top + h * 0.14;
    return FlaskGeometry._(
      size: size,
      crownHeight: crown,
      bodyCenter: center,
      bodyRadius: r,
      neck: Rect.fromLTRB(
        center.dx - neckWidth / 2,
        neckTop,
        center.dx + neckWidth / 2,
        center.dy - r * 0.6,
      ),
      lip: Rect.fromCenter(
        center: Offset(center.dx, neckTop),
        width: neckWidth * 1.35,
        height: h * 0.07,
      ),
      cork: Rect.fromLTRB(
        center.dx - neckWidth * 0.42,
        top + h * 0.01,
        center.dx + neckWidth * 0.42,
        neckTop + h * 0.06,
      ),
    );
  }

  const FlaskGeometry._({
    required this.size,
    required this.crownHeight,
    required this.bodyCenter,
    required this.bodyRadius,
    required this.neck,
    required this.lip,
    required this.cork,
  });

  final Size size;
  final double crownHeight;
  final Offset bodyCenter;
  final double bodyRadius;
  final Rect neck;
  final Rect lip;
  final Rect cork;

  /// The round body as a square, for placing the level number.
  Rect get bodyRect => Rect.fromCircle(center: bodyCenter, radius: bodyRadius);
}
