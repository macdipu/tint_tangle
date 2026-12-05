import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/menu/widgets/daily_icon_card.dart';
import 'package:tint_tangle/features/zen/zen_rules.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_art.dart';

/// Zen Mode entry under the other cards, once it is unlocked.
class MenuZenCard extends StatelessWidget {
  const MenuZenCard({super.key});

  @override
  Widget build(BuildContext context) {
    final cleared = context.select<ProgressCubit, int>(
      (c) => c.state.nextLevel - 1,
    );
    if (!ZenRules.unlocked(cleared)) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: DailyIconCard(
        art: RewardArt.flaskFront,
        base: 'round_green',
        title: 'Zen',
        status: 'Endless',
        semanticLabel: 'Zen Mode, endless calm levels',
        onPressed: () => context.go('/zen'),
      ),
    );
  }
}
