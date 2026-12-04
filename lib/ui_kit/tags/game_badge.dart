import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/theme/game_colors.dart';
import 'package:tint_tangle/ui_kit/theme/game_text_styles.dart';

/// Small glossy pill for "NEW", counts and short tags, pinned to buttons and
/// store items. Named GameBadge so it never clashes with Material's Badge.
class GameBadge extends StatelessWidget {
  const GameBadge({
    required this.text,
    this.color = GameColors.danger,
    this.height = 20,
    this.semanticLabel,
    super.key,
  });

  /// A count, capped at "99+" so the pill stays small.
  factory GameBadge.count(
    int count, {
    Color color = GameColors.danger,
    double height = 20,
    String? semanticLabel,
    Key? key,
  }) => GameBadge(
    text: count > 99 ? '99+' : '$count',
    color: color,
    height: height,
    semanticLabel: semanticLabel,
    key: key,
  );

  final String text;
  final Color color;
  final double height;

  /// Read by screen readers instead of [text].
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final top = Color.lerp(color, const Color(0xFFFFFFFF), 0.35)!;
    final bottom = Color.lerp(color, const Color(0xFF000000), 0.15)!;
    return Semantics(
      label: semanticLabel ?? text,
      excludeSemantics: true,
      child: Container(
        height: height,
        constraints: BoxConstraints(minWidth: height),
        padding: EdgeInsets.symmetric(horizontal: height * 0.3),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [top, bottom],
          ),
          borderRadius: BorderRadius.circular(height / 2),
          border: Border.all(color: GameColors.outline, width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: GameColors.shadow,
              offset: Offset(1, 2),
              blurRadius: 2,
            ),
          ],
        ),
        child: Text(
          text,
          maxLines: 1,
          style: GameTextStyles.badge.copyWith(fontSize: height * 0.6),
        ),
      ),
    );
  }
}
