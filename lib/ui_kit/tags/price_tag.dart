import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/theme/game_colors.dart';
import 'package:tint_tangle/ui_kit/theme/game_text_styles.dart';

/// Coin icon + outlined amount. Turns the number red when the player can't
/// afford it, so a price never has to be tapped to find out.
class PriceTag extends StatelessWidget {
  const PriceTag({
    required this.amount,
    this.canAfford = true,
    this.size = 20,
    this.semanticLabel,
    super.key,
  });

  static const coinAsset = 'assets/images/icons/icon_coin.png';

  final int amount;
  final bool canAfford;

  /// Height of the coin; the number scales with it.
  final double size;

  /// Read by screen readers; defaults to "N coins".
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final label =
        semanticLabel ?? '$amount coins${canAfford ? '' : ', not enough'}';
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(coinAsset, width: size, height: size),
          SizedBox(width: size * 0.2),
          Text(
            '$amount',
            maxLines: 1,
            style: GameTextStyles.counter.copyWith(
              fontSize: size * 0.9,
              color: canAfford ? GameColors.textPrimary : GameColors.danger,
            ),
          ),
        ],
      ),
    );
  }
}
