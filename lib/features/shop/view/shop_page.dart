import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:tint_tangle/data/repositories/cosmetics_repository.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/shop/cosmetics.dart';
import 'package:tint_tangle/features/shop/cubit/cosmetics_cubit.dart';
import 'package:tint_tangle/features/shop/widgets/background_card.dart';
import 'package:tint_tangle/features/shop/widgets/bonus_coins_button.dart';
import 'package:tint_tangle/features/shop/widgets/calm_hour_card.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Spend coins on backgrounds and Calm Hour. More item types and the shop
/// counter scene arrive with the full Store redesign (M12).
class ShopPage extends StatelessWidget {
  const ShopPage({super.key});

  @override
  Widget build(BuildContext context) {
    final coins = context.select<EconomyCubit, int>((c) => c.state);
    return GameScreen(
      title: 'Store',
      onBack: () => context.go('/'),
      trailing: [CoinCounter(value: coins)],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const Center(child: BonusCoinsButton()),
          const SizedBox(height: 12),
          CalmHourCard(coins: coins),
          const SizedBox(height: 16),
          GamePanel(
            title: 'Backgrounds',
            style: GamePanelStyle.wood,
            child: BlocBuilder<CosmeticsCubit, CosmeticsSave>(
              builder: (context, save) => GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.only(top: 4),
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.66,
                children: [
                  for (final item in Cosmetics.backgrounds)
                    BackgroundCard(
                      item: item,
                      owned: save.ownedBackgrounds.contains(item.id),
                      equipped: save.background == item.id,
                      coins: coins,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
