import 'dart:ui';

/// Shared colors for runtime rendering and the offline asset generators.
abstract final class TintPalette {
  /// 12 liquid colors. Picked for distinct hue AND lightness so they stay
  /// separable for color-blind players, who also get a symbol per color.
  static const liquid = <Color>[
    Color(0xFFE6452F), // 0 vermilion
    Color(0xFFF59E0B), // 1 amber
    Color(0xFFFFE14D), // 2 yellow
    Color(0xFF3FBF5F), // 3 green
    Color(0xFF14B8A6), // 4 teal
    Color(0xFF4DB5FF), // 5 sky
    Color(0xFF2F5BFF), // 6 blue
    Color(0xFF8E4DFF), // 7 violet
    Color(0xFFE040C8), // 8 magenta
    Color(0xFFFF8FB8), // 9 pink
    Color(0xFF9A5B34), // 10 brown
    Color(0xFFD8DCE6), // 11 silver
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
