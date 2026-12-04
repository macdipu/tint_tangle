import 'dart:ui';

/// Shared colors for runtime rendering and the offline asset generators.
abstract final class TintPalette {
  /// 12 liquid colors. Picked for distinct hue AND lightness so they stay
  /// separable for color-blind players, who also get a symbol per color.
  /// Neighbours that share a hue family (red/amber, sky/blue, green/teal,
  /// blue/violet) differ by at least ~20 CIELAB L* so they also read apart
  /// in greyscale; the palette test guards the distances. Order is fixed:
  /// levels store colour ids.
  static const liquid = <Color>[
    Color(0xFFD92B3A), // 0 crimson red (L* 48)
    Color(0xFFFFA41C), // 1 amber (L* 75)
    Color(0xFFFFE14D), // 2 yellow (L* 90)
    Color(0xFF6BD65A), // 3 leaf green (L* 77)
    Color(0xFF0F8F86), // 4 deep teal (L* 54)
    Color(0xFF5CC8FF), // 5 sky (L* 77)
    Color(0xFF2447D6), // 6 royal blue (L* 37)
    Color(0xFFA469FF), // 7 violet (L* 57)
    Color(0xFFE0309F), // 8 magenta (L* 52)
    Color(0xFFFF9CC8), // 9 pink (L* 76)
    Color(0xFF7E4A2A), // 10 brown (L* 37)
    Color(0xFFD8DCE6), // 11 silver (L* 88)
  ];

  /// Symbol names for color-blind mode, same order as [liquid].
  static const symbols = <String>[
    'circle',
    'square',
    'triangle',
    'diamond',
    'star',
    'heart',
    'cross',
    'moon',
    'drop',
    'hexagon',
    'bolt',
    'ring',
  ];

  // Alchemy-lab backdrop.
  static const backgroundTop = Color(0xFF2A0F4A);
  static const backgroundBottom = Color(0xFF14062B);
  static const backgroundGlow = Color(0xFF7B3FD0);

  // Brass pedestal.
  static const brassLight = Color(0xFFFFB84D);
  static const brassMid = Color(0xFFFF8A1F);
  static const brassDark = Color(0xFFB8520A);

  // UI.
  static const gold = Color(0xFFFFC93C);
  static const goldDark = Color(0xFFE08A00);
  static const uiGreen = Color(0xFF3DDC84);
  static const uiPurple = Color(0xFF9B5CFF);
  static const uiBlue = Color(0xFF4DB8FF);
  static const uiRed = Color(0xFFFF5A5F);
}
