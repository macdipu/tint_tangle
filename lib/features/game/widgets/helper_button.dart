import 'package:flutter/widgets.dart';
import 'package:tint_tangle/l10n/l10n.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// A big round helper under the board (undo, extra bottle, hint, restart).
///
/// [count] pins a count badge to the corner. Under the button sits what the
/// helper costs: an [AdBadge] when [showAd] (short of coins, ad ready), else
/// a [PriceTag] for [price] that turns red when it can't be afforded.
class HelperButton extends StatelessWidget {
  const HelperButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.base = 'round_purple',
    this.count,
    this.price,
    this.canAfford = true,
    this.showAd = false,
    this.size = 60,
    super.key,
  });

  final String icon;

  /// Spoken name, e.g. "Extra bottle".
  final String label;
  final GamePressCallback? onPressed;
  final String base;
  final int? count;
  final int? price;
  final bool canAfford;
  final bool showAd;
  final double size;

  static const _tagHeight = 22.0;

  // Dark glass capsule so the price reads over any background.
  static const _tagDecoration = BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF45207A), Color(0xFF1E0838)],
    ),
    borderRadius: BorderRadius.all(Radius.circular(12)),
    border: Border.fromBorderSide(
      BorderSide(color: GameColors.brass, width: 1.5),
    ),
  );

  // The round button appends the count badge itself; the tag below is
  // excluded, so its meaning is spoken here.
  String _semantics(AppLocalizations l10n) => [
    label,
    if (showAd)
      l10n.helperWatchAd
    else if (price case final p?)
      if (canAfford) l10n.helperPrice(p) else l10n.helperPriceShort(p),
  ].join(', ');

  @override
  Widget build(BuildContext context) {
    final price = this.price;
    final count = this.count;
    final tag = showAd
        ? const AdBadge()
        : price == null
        ? null
        : DecoratedBox(
            decoration: _tagDecoration,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(3, 2, 8, 2),
              child: PriceTag(
                amount: price,
                canAfford: canAfford,
                size: _tagHeight - 6,
              ),
            ),
          );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RoundIconButton(
          icon: icon,
          base: base,
          size: size,
          badge: count == null ? null : '$count',
          semanticLabel: _semantics(context.l10n),
          onPressed: onPressed,
        ),
        SizedBox(
          height: _tagHeight + 4,
          child: tag == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: ExcludeSemantics(child: tag),
                ),
        ),
      ],
    );
  }
}
