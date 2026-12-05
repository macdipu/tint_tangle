import 'dart:math' as math;
import 'dart:ui';

import 'package:tint_tangle/core/constants/palette.dart';

/// Shape paths for colour-blind mode, one per liquid colour id
/// (names in [TintPalette.symbols]).
///
/// Paths are built once, centred on the origin and fitting a circle of
/// [radius], so drawing only translates the canvas.
abstract final class ColourSymbols {
  /// Half the symbol size in bottle design units (a layer band is 90 tall).
  static const radius = 22.0;

  static final List<Path> _paths = List.unmodifiable([
    for (final name in TintPalette.symbols) _build(name),
  ]);

  static final Map<Color, int> _ids = {
    for (var i = 0; i < TintPalette.liquid.length; i++)
      TintPalette.liquid[i]: i,
  };

  /// Number of distinct symbols.
  static int get count => _paths.length;

  /// Cached path for colour [id]; ids past the palette wrap around like the
  /// board colours do.
  static Path forId(int id) => _paths[id % _paths.length];

  /// A question mark for a covered layer, the same size as the symbols.
  static final Path question = _question();

  /// Colour id of a palette [color], or null for a colour outside it.
  static int? idOf(Color color) => _ids[color];

  static Path _build(String name) {
    const r = radius;
    switch (name) {
      case 'circle':
        return Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r));
      case 'square':
        return Path()..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromCircle(center: Offset.zero, radius: r * 0.8),
            const Radius.circular(3),
          ),
        );
      case 'triangle':
        return _polygon(3, r * 1.05, -math.pi / 2, dy: r * 0.15);
      case 'diamond':
        return _polygon(4, r, -math.pi / 2);
      case 'star':
        return _star(5, r * 1.05, r * 0.45);
      case 'heart':
        return Path()
          ..moveTo(0, r * 0.95)
          ..cubicTo(-r * 1.15, 0, -r * 0.8, -r * 1.05, 0, -r * 0.45)
          ..cubicTo(r * 0.8, -r * 1.05, r * 1.15, 0, 0, r * 0.95)
          ..close();
      case 'cross':
        // A plus rather than an X, so it never reads as a thin star.
        const t = r * 0.34;
        return Path()..addPolygon(const [
          Offset(-t, -r),
          Offset(t, -r),
          Offset(t, -t),
          Offset(r, -t),
          Offset(r, t),
          Offset(t, t),
          Offset(t, r),
          Offset(-t, r),
          Offset(-t, t),
          Offset(-r, t),
          Offset(-r, -t),
          Offset(-t, -t),
        ], true);
      case 'moon':
        return Path.combine(
          PathOperation.difference,
          Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r)),
          Path()..addOval(
            Rect.fromCircle(
              center: const Offset(r * 0.55, -r * 0.25),
              radius: r,
            ),
          ),
        );
      case 'drop':
        return Path()
          ..moveTo(0, -r)
          ..quadraticBezierTo(r * 0.85, r * 0.05, r * 0.7, r * 0.4)
          ..arcToPoint(
            const Offset(-r * 0.7, r * 0.4),
            radius: const Radius.circular(r * 0.72),
          )
          ..quadraticBezierTo(-r * 0.85, r * 0.05, 0, -r)
          ..close();
      case 'hexagon':
        return _polygon(6, r, 0);
      case 'bolt':
        return Path()..addPolygon([
          const Offset(r * 0.25, -r),
          const Offset(-r * 0.6, r * 0.15),
          const Offset(-r * 0.05, r * 0.15),
          const Offset(-r * 0.25, r),
          const Offset(r * 0.6, -r * 0.15),
          const Offset(r * 0.05, -r * 0.15),
        ], true);
      case 'ring':
        return Path()
          ..fillType = PathFillType.evenOdd
          ..addOval(Rect.fromCircle(center: Offset.zero, radius: r))
          ..addOval(Rect.fromCircle(center: Offset.zero, radius: r * 0.5));
    }
    throw ArgumentError.value(name, 'name', 'unknown colour symbol');
  }

  static Path _question() {
    const r = radius;
    const cy = -r * 0.38;
    // The hook: a ring cut open at the lower left, ending above the stem.
    final ring = Path.combine(
      PathOperation.difference,
      Path()..addOval(
        Rect.fromCircle(center: const Offset(0, cy), radius: r * 0.62),
      ),
      Path()..addOval(
        Rect.fromCircle(center: const Offset(0, cy), radius: r * 0.3),
      ),
    );
    final hook = Path.combine(
      PathOperation.difference,
      ring,
      Path()..addRect(const Rect.fromLTRB(-r, cy, 0, r)),
    );
    final stem = Path()
      ..addRect(
        const Rect.fromLTRB(-r * 0.16, cy + r * 0.3, r * 0.16, r * 0.45),
      );
    final dot = Path()
      ..addOval(
        Rect.fromCircle(center: const Offset(0, r * 0.78), radius: r * 0.19),
      );
    return Path.combine(
      PathOperation.union,
      Path.combine(PathOperation.union, hook, stem),
      dot,
    );
  }

  static Path _polygon(int sides, double r, double start, {double dy = 0}) {
    return Path()..addPolygon([
      for (var i = 0; i < sides; i++)
        Offset(
          r * math.cos(start + i * 2 * math.pi / sides),
          dy + r * math.sin(start + i * 2 * math.pi / sides),
        ),
    ], true);
  }

  static Path _star(int points, double outer, double inner) {
    return Path()..addPolygon([
      for (var i = 0; i < points * 2; i++)
        Offset(
          (i.isEven ? outer : inner) *
              math.cos(-math.pi / 2 + i * math.pi / points),
          (i.isEven ? outer : inner) *
              math.sin(-math.pi / 2 + i * math.pi / points),
        ),
    ], true);
  }
}
