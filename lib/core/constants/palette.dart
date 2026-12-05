import 'dart:ui';

/// Shared colors for runtime rendering and the offline asset generators.
abstract final class TintPalette {
  /// 12 liquid colors, tuned by a search for the largest smallest gap: every
  /// pair is at least ~29 CIEDE2000 apart (was ~20). Same-family pairs
  /// (red/amber, sky/blue, green/teal, blue/violet) also differ by 18+ L* so
  /// they read apart in greyscale; colour-blind players also get a symbol.
  ///
  /// Levels use ids 0..n-1, so the order matters most: early levels see the
  /// most different colours first (the first two are ~63 apart, the first
  /// four ~32). Changing a colour changes no level. The palette test guards
  /// all of this.
  static const liquid = <Color>[
    Color(0xFFFA2624), // 0 red (L* 54)
    Color(0xFFFFFC2E), // 1 lemon yellow (L* 96)
    Color(0xFF0045B4), // 2 royal blue (L* 33)
    Color(0xFF3BB961), // 3 green (L* 67)
    Color(0xFFFFA8BF), // 4 pink (L* 78)
    Color(0xFF0AB9FF), // 5 sky (L* 71)
    Color(0xFF714310), // 6 brown (L* 33)
    Color(0xFF9B82FF), // 7 violet (L* 62)
    Color(0xFF137673), // 8 deep teal (L* 45)
    Color(0xFFBE008C), // 9 magenta (L* 43)
    Color(0xFFEEF4F0), // 10 silver (L* 96)
    Color(0xFFFFA30E), // 11 amber (L* 74)
  ];

  /// A covered layer (hidden-layers mechanic): smoky violet, darker than
  /// any liquid so it never reads as a colour to sort.
  static const mystery = Color(0xFF3A2456);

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
