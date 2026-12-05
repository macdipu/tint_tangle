import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/potion_shop/cubit/potion_shop_cubit.dart';
import 'package:tint_tangle/features/potion_shop/potion_shop_rules.dart';
import 'package:tint_tangle/features/potion_shop/widgets/familiar_card.dart';
import 'package:tint_tangle/features/potion_shop/widgets/order_card.dart';
import 'package:tint_tangle/features/potion_shop/widgets/order_served_popup.dart';
import 'package:tint_tangle/features/potion_shop/widgets/potion_chip.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// The Potion Shop: the familiar, customers' waiting orders and the shelf
/// of potions made in levels. Every finished bottle becomes a potion, so
/// each level feeds an order.
class PotionShopPage extends StatefulWidget {
  const PotionShopPage({super.key});

  @override
  State<PotionShopPage> createState() => _PotionShopPageState();
}

class _PotionShopPageState extends State<PotionShopPage> {
  @override
  void initState() {
    super.initState();
    // Restocks orders that came due while the page was closed.
    unawaited(context.read<PotionShopCubit>().load());
  }

  Future<void> _serve(int index) async {
    final paid = await context.read<PotionShopCubit>().serve(index);
    if (!mounted || paid == 0) return;
    await showOrderServed(context, coins: paid);
  }

  Future<void> _refresh(int index) async {
    final ok = await context.read<PotionShopCubit>().refresh(index);
    if (!mounted || ok) return;
    GameToast.show(
      context,
      message: 'Not enough coins',
      icon: GameToastIcon.coin,
    );
  }

  @override
  Widget build(BuildContext context) {
    final coins = context.select<EconomyCubit, int>((c) => c.state);
    final state = context.watch<PotionShopCubit>().state;
    final save = state.save;
    final next = PotionShopRules.nextRestock(save);
    return GameScreen(
      title: 'Potion Shop',
      onBack: () => context.go('/'),
      trailing: [CoinCounter(value: coins)],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                children: [
                  FamiliarCard(state: state, coins: coins),
                  const SizedBox(height: 12),
                  for (final (i, order) in save.orders.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: OrderCard(
                        order: order,
                        held: save.potions,
                        coins: coins,
                        onServe: () => _serve(i),
                        onRefresh: () => _refresh(i),
                      ),
                    ),
                  if (next != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        'New customers ${_when(next)}',
                        style: GameTextStyles.caption,
                      ),
                    ),
                  GamePanel(
                    title: 'Shelf',
                    child: save.potions.isEmpty
                        ? const Text(
                            'Finish bottles in levels to make potions.',
                            textAlign: TextAlign.center,
                            style: GameTextStyles.body,
                          )
                        : Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              for (final e
                                  in (save.potions.entries.toList()
                                    ..sort((a, b) => a.key - b.key)))
                                PotionChip(color: e.key, count: e.value),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _when(DateTime at) {
    final left = at.difference(DateTime.now());
    if (left.inMinutes <= 0) return 'arrive soon';
    if (left.inHours >= 1) {
      return 'in ${left.inHours} h ${left.inMinutes % 60} m';
    }
    return 'in ${left.inMinutes} m';
  }
}
