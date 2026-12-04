import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/ui_kit/theme/game_colors.dart';
import 'package:tint_tangle/ui_kit/theme/game_fonts.dart';

/// App-wide [ThemeData]. Setting the font here means any Text without an
/// explicit family (including leftover Material parts) uses the game font,
/// never Roboto. Sizes stay Material's so existing screens keep their layout
/// until G2 restyles them with GameTextStyles.
abstract final class GameTheme {
  static ThemeData build() => ThemeData(
    brightness: Brightness.dark,
    fontFamily: GameFonts.family,
    scaffoldBackgroundColor: GameColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: GameColors.primary,
      brightness: Brightness.dark,
    ),
  );
}
