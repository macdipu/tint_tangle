import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/shop/cosmetics.dart';
import 'package:tint_tangle/features/shop/cubit/cosmetics_cubit.dart';
import 'package:tint_tangle/ui_kit/buttons/game_button.dart';
import 'package:tint_tangle/ui_kit/buttons/game_button_variant.dart';
import 'package:tint_tangle/ui_kit/buttons/round_icon_button.dart';

/// Home: continue at the next level or open the level grid.
class MenuPage extends StatelessWidget {
  const MenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    final background = context.select<CosmeticsCubit, String>(
      (c) => Cosmetics.backgroundById(c.state.background).asset,
    );
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(background),
            fit: BoxFit.cover,
          ),
        ),
        child: SizedBox.expand(
          child: SafeArea(
            child: Stack(
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: RoundIconButton(
                      icon: 'icon_settings',
                      size: 48,
                      onPressed: () => context.go('/settings'),
                    ),
                  ),
                ),
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Tint Tangle',
                        style: TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          shadows: [
                            Shadow(color: Colors.black87, blurRadius: 8),
                          ],
                        ),
                      ),
                      const SizedBox(height: 48),
                      BlocBuilder<ProgressCubit, ProgressState>(
                        builder: (context, p) => GameButton(
                          label: p.nextLevel == 1
                              ? 'Play'
                              : 'Level ${p.nextLevel}',
                          width: 240,
                          onPressed: () => context.go('/play/${p.nextLevel}'),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const _DailyButtons(),
                      GameButton(
                        label: 'Shop',
                        variant: GameButtonVariant.gold,
                        width: 240,
                        onPressed: () => context.go('/shop'),
                      ),
                      const SizedBox(height: 16),
                      GameButton(
                        label: 'Levels',
                        variant: GameButtonVariant.secondary,
                        width: 240,
                        onPressed: () => context.go('/levels'),
                      ),
                      if (kDebugMode) ...[
                        const SizedBox(height: 16),
                        GameButton(
                          label: 'UI kit',
                          variant: GameButtonVariant.info,
                          width: 240,
                          onPressed: () => context.go('/kit'),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Daily reward stamp and Daily Challenge, shown once they unlock.
class _DailyButtons extends StatelessWidget {
  const _DailyButtons();

  @override
  Widget build(BuildContext context) {
    final cleared = context.select<ProgressCubit, int>(
      (c) => c.state.nextLevel - 1,
    );
    return BlocBuilder<DailyCubit, DailyState>(
      builder: (context, daily) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (cleared >= DailyRules.calendarUnlockLevel &&
                daily.rewardAvailable) ...[
              GameButton(
                label: 'Daily +${daily.nextReward}',
                variant: GameButtonVariant.gold,
                width: 240,
                onPressed: () async {
                  final coins = await context.read<DailyCubit>().claimReward();
                  if (!context.mounted) return;
                  await context.read<EconomyCubit>().earn(coins);
                },
              ),
              const SizedBox(height: 16),
            ],
            if (cleared >= DailyRules.challengeUnlockLevel) ...[
              GameButton(
                label: daily.challengeDone
                    ? 'Challenge done'
                    : 'Daily Challenge',
                variant: GameButtonVariant.info,
                width: 240,
                onPressed: daily.challengeDone
                    ? null
                    : () => context.go('/daily'),
              ),
              const SizedBox(height: 16),
            ],
          ],
        );
      },
    );
  }
}
