import 'dart:ui';

import 'package:tint_tangle/core/constants/palette.dart';

/// Colour tokens for UI built from the Game UI kit.
///
/// Values come from [TintPalette] so screens, Flame rendering and the asset
/// generators share one palette. Liquid colours stay in [TintPalette.liquid]
/// and are never re-tinted here.
abstract final class GameColors {
  // Backdrop.
  static const Color background = TintPalette.backgroundBottom;
  static const Color backgroundTop = TintPalette.backgroundTop;
  static const Color glow = TintPalette.backgroundGlow;

  // Brand and actions.
  static const Color primary = TintPalette.uiPurple;
  static const Color success = TintPalette.uiGreen;
  static const Color info = TintPalette.uiBlue;
  static const Color danger = TintPalette.uiRed;
  static const Color gold = TintPalette.gold;
  static const Color goldDark = TintPalette.goldDark;

  // Brass trim for panels and ribbons, matching the pedestal art.
  static const Color brassLight = TintPalette.brassLight;
  static const Color brass = TintPalette.brassMid;
  static const Color brassDark = TintPalette.brassDark;

  // Text.
  static const textPrimary = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFFD9C8F5);
  static const textMuted = Color(0xFF9C86C2);

  /// Dark plum instead of black so outlines sit in the purple lab look.
  static const outline = Color(0xFF1E0838);
  static const shadow = Color(0x99000000);

  /// Dim layer behind popups and sheets.
  static const scrim = Color(0xB314062B);
}
