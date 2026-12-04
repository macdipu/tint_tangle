import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/ui_kit/theme/game_colors.dart';
import 'package:tint_tangle/ui_kit/theme/game_fonts.dart';

/// Text styles for the Game UI kit, all in the bundled font.
abstract final class GameTextStyles {
  /// Big screen titles and ribbons ("Level complete!").
  static const title = TextStyle(
    fontFamily: GameFonts.family,
    fontSize: 34,
    fontWeight: FontWeight.w700,
    height: 1.1,
    color: GameColors.textPrimary,
    shadows: [..._outline3, _drop4],
  );

  /// Panel and popup headings.
  static const heading = TextStyle(
    fontFamily: GameFonts.family,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.15,
    color: GameColors.textPrimary,
    shadows: [..._outline2, _drop3],
  );

  /// Labels on candy buttons.
  static const button = TextStyle(
    fontFamily: GameFonts.family,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: GameColors.textPrimary,
    shadows: [..._outline2, _drop2],
  );

  static const body = TextStyle(
    fontFamily: GameFonts.family,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 1.3,
    color: GameColors.textPrimary,
  );

  static const caption = TextStyle(
    fontFamily: GameFonts.family,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: GameColors.textSecondary,
  );

  /// Coin, star and move counters. Tabular figures keep a counting-up
  /// number from jittering sideways.
  static const counter = TextStyle(
    fontFamily: GameFonts.family,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: GameColors.textPrimary,
    fontFeatures: [FontFeature.tabularFigures()],
    shadows: [..._outline2, _drop2],
  );

  /// Small numbers in badges and price tags.
  static const badge = TextStyle(
    fontFamily: GameFonts.family,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: GameColors.textPrimary,
    fontFeatures: [FontFeature.tabularFigures()],
    shadows: [..._outline1],
  );

  // A stroke paint would need a second Text stacked under the fill, so the
  // outline is faked with eight offset shadows: one widget, cheap to paint.
  static const _outline1 = [
    Shadow(color: GameColors.outline, offset: Offset(-1, -1)),
    Shadow(color: GameColors.outline, offset: Offset(0, -1)),
    Shadow(color: GameColors.outline, offset: Offset(1, -1)),
    Shadow(color: GameColors.outline, offset: Offset(-1, 0)),
    Shadow(color: GameColors.outline, offset: Offset(1, 0)),
    Shadow(color: GameColors.outline, offset: Offset(-1, 1)),
    Shadow(color: GameColors.outline, offset: Offset(0, 1)),
    Shadow(color: GameColors.outline, offset: Offset(1, 1)),
  ];

  static const _outline2 = [
    Shadow(color: GameColors.outline, offset: Offset(-2, -2)),
    Shadow(color: GameColors.outline, offset: Offset(0, -2)),
    Shadow(color: GameColors.outline, offset: Offset(2, -2)),
    Shadow(color: GameColors.outline, offset: Offset(-2, 0)),
    Shadow(color: GameColors.outline, offset: Offset(2, 0)),
    Shadow(color: GameColors.outline, offset: Offset(-2, 2)),
    Shadow(color: GameColors.outline, offset: Offset(0, 2)),
    Shadow(color: GameColors.outline, offset: Offset(2, 2)),
  ];

  static const _outline3 = [
    Shadow(color: GameColors.outline, offset: Offset(-3, -3)),
    Shadow(color: GameColors.outline, offset: Offset(0, -3)),
    Shadow(color: GameColors.outline, offset: Offset(3, -3)),
    Shadow(color: GameColors.outline, offset: Offset(-3, 0)),
    Shadow(color: GameColors.outline, offset: Offset(3, 0)),
    Shadow(color: GameColors.outline, offset: Offset(-3, 3)),
    Shadow(color: GameColors.outline, offset: Offset(0, 3)),
    Shadow(color: GameColors.outline, offset: Offset(3, 3)),
  ];

  // Light comes from the top-left (style guide), so drops fall down-right.
  static const _drop2 = Shadow(
    color: GameColors.shadow,
    offset: Offset(1, 3),
    blurRadius: 2,
  );
  static const _drop3 = Shadow(
    color: GameColors.shadow,
    offset: Offset(2, 4),
    blurRadius: 3,
  );
  static const _drop4 = Shadow(
    color: GameColors.shadow,
    offset: Offset(2, 6),
    blurRadius: 4,
  );
}
