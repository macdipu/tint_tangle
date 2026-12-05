import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Helpers to keep for later: each row shows how many the player holds and
/// buys one at the base price. A level uses held helpers before coins.
class HelperShopCard extends StatelessWidget {
  const HelperShopCard({required this.coins, super.key});

  /// Current balance, so prices turn red before they are tapped.
  final int coins;

  static const List<(HelperItem, String, String, String)> _rows = [
    (HelperItem.hint, 'icon_hint', 'Hint', 'Shows the next good pour.'),
    (
      HelperItem.extraBottle,
      'icon_add_bottle',
      'Extra bottle',
      'One more empty bottle.',
    ),
    (HelperItem.undoPack, 'icon_undo', 'Undo pack', 'Five more undos.'),
    (
      HelperItem.streakFreeze,
      'icon_star',
      'Streak freeze',
      'Saves your Daily streak if you miss a day.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final ledger = context.read<EconomyCubit>().ledger;
    return GamePanel(
      title: 'Helpers',
      child: ListenableBuilder(
        listenable: ledger,
        builder: (context, _) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Keep some for hard levels. Held helpers are used first.',
              textAlign: TextAlign.center,
              style: GameTextStyles.body,
            ),
            const SizedBox(height: 10),
            for (final (item, icon, name, about) in _rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: _HelperRow(
                  item: item,
                  icon: icon,
                  name: name,
                  about: about,
                  held: ledger.itemCount(item),
                  canAfford: coins >= item.basePrice,
                  full:
                      item.maxHeld != null &&
                      ledger.itemCount(item) >= item.maxHeld!,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HelperRow extends StatelessWidget {
  const _HelperRow({
    required this.item,
    required this.icon,
    required this.name,
    required this.about,
    required this.held,
    required this.canAfford,
    required this.full,
  });

  final HelperItem item;
  final String icon;
  final String name;
  final String about;
  final int held;
  final bool canAfford;

  /// Holding the most allowed: no more can be bought.
  final bool full;

  Future<void> _buy(BuildContext context) async {
    final ledger = context.read<EconomyCubit>().ledger;
    final bought = await ledger.buyHelper(item, price: item.basePrice);
    if (!context.mounted) return;
    GameToast.show(
      context,
      message: bought ? '$name added' : 'Not enough coins',
      icon: GameToastIcon.coin,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Image.asset('assets/images/icons/$icon.png', width: 40, height: 40),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$name  x$held', style: GameTextStyles.body),
              Text(about, style: GameTextStyles.caption),
            ],
          ),
        ),
        GameButton(
          label: full ? 'Full' : 'Buy',
          variant: GameButtonVariant.gold,
          price: full ? null : item.basePrice,
          canAfford: canAfford,
          width: 130,
          semanticLabel: 'Buy one $name',
          onPressed: full ? null : () => _buy(context),
        ),
      ],
    );
  }
}
