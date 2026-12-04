import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/theme/game_colors.dart';
import 'package:tint_tangle/ui_kit/theme/game_text_styles.dart';

/// Gold "play + AD" pill on buttons that show a rewarded ad, so the player
/// always knows before tapping that an ad will play (rewarded ads are
/// opt-in, CLAUDE.md §5).
class AdBadge extends StatelessWidget {
  const AdBadge({
    this.height = 22,
    this.text = 'AD',
    this.semanticLabel = 'Watch an ad',
    super.key,
  });

  static const playAsset = 'assets/images/kit/ad_play.png';

  final double height;
  final String text;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: Container(
        height: height,
        padding: EdgeInsets.only(left: height * 0.08, right: height * 0.3),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF6B3FA8), GameColors.primary],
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
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(playAsset, width: height * 0.85, height: height * 0.85),
            SizedBox(width: height * 0.12),
            Text(
              text,
              maxLines: 1,
              style: GameTextStyles.badge.copyWith(
                fontSize: height * 0.55,
                color: GameColors.gold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
