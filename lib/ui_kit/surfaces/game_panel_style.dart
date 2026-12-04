import 'dart:ui';

import 'package:tint_tangle/ui_kit/surfaces/surface_art.dart';
import 'package:tint_tangle/ui_kit/theme/game_colors.dart';

/// The two lab panel looks.
enum GamePanelStyle {
  /// Wood frame around parchment: dark ink text. Lists, notes, rewards.
  wood(SurfaceArt.panelWood, Color(0xFF4A2A14)),

  /// Brass frame around dark lab glass: light text. Popups, sheets.
  brass(SurfaceArt.panelBrass, GameColors.textPrimary);

  GamePanelStyle(this.asset, this.textColor);

  final String asset;

  /// Body text colour that reads on this panel's inside.
  final Color textColor;
}
