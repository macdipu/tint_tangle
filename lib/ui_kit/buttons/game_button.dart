import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/buttons/game_button_variant.dart';
import 'package:tint_tangle/ui_kit/buttons/game_pressable.dart';
import 'package:tint_tangle/ui_kit/tags/ad_badge.dart';
import 'package:tint_tangle/ui_kit/tags/price_tag.dart';
import 'package:tint_tangle/ui_kit/theme/game_text_styles.dart';

/// Wide candy button: the kit's replacement for Elevated/TextButton.
///
/// Optional leading [icon] (a name in assets/images/icons, e.g.
/// `icon_play`), a [price] in coins shown as a [PriceTag], and an [adBadge]
/// when the press plays a rewarded ad. [onPressed] may return a Future; the
/// button ignores taps until it completes. Null disables it.
class GameButton extends StatelessWidget {
  const GameButton({
    required this.label,
    required this.onPressed,
    this.variant = GameButtonVariant.primary,
    this.icon,
    this.price,
    this.canAfford = true,
    this.adBadge = false,
    this.width = 220,
    this.semanticLabel,
    super.key,
  });

  /// Height / width of the generated button art (480 x 168).
  static const double aspect = 168 / 480;

  // The face sits above the lip, so content centres a little above middle.
  static const _faceCenter = Alignment(0, -0.16);

  final String label;
  final GamePressCallback? onPressed;
  final GameButtonVariant variant;
  final String? icon;
  final int? price;

  /// False paints the [price] red.
  final bool canAfford;
  final bool adBadge;
  final double width;

  /// Read by screen readers; defaults to the label plus price and ad notes.
  final String? semanticLabel;

  String get _semantics =>
      semanticLabel ??
      [
        label,
        if (price != null) '$price coins',
        if (adBadge) 'watch an ad',
      ].join(', ');

  @override
  Widget build(BuildContext context) {
    final height = width * aspect;
    final icon = this.icon;
    final price = this.price;
    return GamePressable(
      onPressed: onPressed,
      semanticLabel: _semantics,
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: Image.asset(variant.asset, fit: BoxFit.fill),
            ),
            Align(
              alignment: _faceCenter,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: width * 0.1),
                child: SizedBox(
                  height: height * 0.5,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Image.asset(
                            'assets/images/icons/$icon.png',
                            width: height * 0.42,
                            height: height * 0.42,
                          ),
                          SizedBox(width: height * 0.08),
                        ],
                        Text(
                          label,
                          maxLines: 1,
                          style: GameTextStyles.button.copyWith(
                            fontSize: height * 0.285,
                          ),
                        ),
                        if (price != null) ...[
                          SizedBox(width: height * 0.14),
                          PriceTag(
                            amount: price,
                            canAfford: canAfford,
                            size: height * 0.3,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (adBadge)
              Positioned(
                top: -height * 0.08,
                right: width * 0.02,
                child: AdBadge(height: height * 0.32),
              ),
          ],
        ),
      ),
    );
  }
}
