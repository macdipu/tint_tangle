import 'package:flutter/widgets.dart';
import 'package:tint_tangle/features/potion_shop/potion_shop_rules.dart';
import 'package:tint_tangle/features/potion_shop/potion_shop_save.dart';
import 'package:tint_tangle/features/potion_shop/widgets/potion_chip.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// One customer's order: who, which potions (held/needed), what it pays,
/// and Serve or a paid swap for a different order.
class OrderCard extends StatelessWidget {
  const OrderCard({
    required this.order,
    required this.held,
    required this.coins,
    required this.onServe,
    required this.onRefresh,
    super.key,
  });

  final PotionOrder order;
  final Map<int, int> held;

  /// Current balance, so the swap price turns red before it is tapped.
  final int coins;
  final VoidCallback onServe;
  final VoidCallback onRefresh;

  bool get _ready =>
      order.wants.entries.every((e) => (held[e.key] ?? 0) >= e.value);

  @override
  Widget build(BuildContext context) {
    return GamePanel(
      style: GamePanelStyle.wood,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${order.customer.title} wants',
            style: GameTextStyles.heading.copyWith(fontSize: 18),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 10,
            alignment: WrapAlignment.center,
            children: [
              for (final e in order.wants.entries)
                PotionChip(
                  color: e.key,
                  count: held[e.key] ?? 0,
                  need: e.value,
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Pays ${order.coins} + ${order.tip} tip',
            style: GameTextStyles.caption,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GameButton(
                label: 'Serve',
                width: 130,
                semanticLabel: 'Serve the ${order.customer.title}',
                onPressed: _ready ? onServe : null,
              ),
              const SizedBox(width: 8),
              GameButton(
                label: 'Swap',
                variant: GameButtonVariant.secondary,
                price: PotionShopRules.refreshPrice,
                canAfford: coins >= PotionShopRules.refreshPrice,
                width: 130,
                semanticLabel: 'Swap for a different order',
                onPressed: onRefresh,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
