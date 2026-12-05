import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/engagement/achievement.dart';
import 'package:tint_tangle/features/engagement/cubit/engagement_cubit.dart';
import 'package:tint_tangle/features/engagement/engagement_rules.dart';
import 'package:tint_tangle/features/engagement/widgets/achievement_row.dart';
import 'package:tint_tangle/features/engagement/widgets/mission_row.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Today's three missions, the free and milestone chests and the win
/// streak. Every reward is fixed and shown before it is taken.
class MissionsPage extends StatefulWidget {
  const MissionsPage({super.key});

  @override
  State<MissionsPage> createState() => _MissionsPageState();
}

class _MissionsPageState extends State<MissionsPage> {
  @override
  void initState() {
    super.initState();
    unawaited(context.read<EngagementCubit>().load());
  }

  void _paid(int coins, {bool hint = false}) {
    if (!mounted || coins == 0) return;
    GameToast.show(
      context,
      message: hint ? '+$coins coins and a hint' : '+$coins coins',
      icon: GameToastIcon.coin,
    );
  }

  @override
  Widget build(BuildContext context) {
    final coins = context.select<EconomyCubit, int>((c) => c.state);
    final cubit = context.watch<EngagementCubit>();
    final state = cubit.state;
    final save = state.save;
    final next = EngagementRules.nextChest(save.lastChestMs);
    final nextMilestone =
        (save.milestonesClaimed + 1) * EngagementRules.milestoneLevels;
    return GameScreen(
      title: 'Missions',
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
                  if (save.returnGiftPending) ...[
                    GamePanel(
                      title: 'Welcome back!',
                      child: Column(
                        children: [
                          const Text(
                            'The lab kept a gift for you.',
                            style: GameTextStyles.body,
                          ),
                          const SizedBox(height: 8),
                          GameButton(
                            label: '+${EngagementRules.returnCoins} and a hint',
                            variant: GameButtonVariant.gold,
                            width: 280,
                            onPressed: () async => _paid(
                              await cubit.claimReturnGift(),
                              hint: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  GamePanel(
                    title: 'Today',
                    child: Column(
                      children: [
                        for (final (i, m) in state.missions.indexed)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: MissionRow(
                              mission: m,
                              onClaim: () async =>
                                  _paid(await cubit.claimMission(i)),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  GamePanel(
                    title: 'Chests',
                    child: Column(
                      children: [
                        GameButton(
                          label: state.chestReady
                              ? 'Free chest +${EngagementRules.chestCoins}'
                              : 'Next chest ${_when(next)}',
                          variant: GameButtonVariant.gold,
                          width: 280,
                          onPressed: state.chestReady
                              ? () async => _paid(await cubit.openChest())
                              : null,
                        ),
                        const SizedBox(height: 8),
                        GameButton(
                          label: state.milestonesReady > 0
                              ? 'Level chest +${EngagementRules.milestoneCoins}'
                              : 'Level chest at $nextMilestone',
                          width: 280,
                          onPressed: state.milestonesReady > 0
                              ? () async => _paid(
                                  await cubit.openMilestone(),
                                  hint: true,
                                )
                              : null,
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'A free chest every 4 hours. A level chest every '
                          '10 levels: coins and a hint.',
                          textAlign: TextAlign.center,
                          style: GameTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  GamePanel(
                    title: 'Win streak',
                    child: Column(
                      children: [
                        StreakFlame(days: save.winStreak, label: 'Win streak'),
                        Text(
                          '${save.winStreak} in a row, best ${save.bestStreak}',
                          style: GameTextStyles.body,
                        ),
                        const Text(
                          'Win without restarting. Bonus coins at 3, 5 and '
                          'every 10 wins.',
                          textAlign: TextAlign.center,
                          style: GameTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  GamePanel(
                    title: 'Achievements',
                    child: Column(
                      children: [
                        for (final a in Achievement.values)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: AchievementRow(
                              achievement: a,
                              stats: state.stats,
                              claimed: save.achievements.contains(a.id),
                              onClaim: () async =>
                                  _paid(await cubit.claimAchievement(a)),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  GameButton(
                    label: 'Your stats',
                    width: 280,
                    onPressed: () => context.go('/profile'),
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
    if (left.inMinutes <= 0) return 'soon';
    if (left.inHours >= 1) {
      return 'in ${left.inHours} h ${left.inMinutes % 60} m';
    }
    return 'in ${left.inMinutes} m';
  }
}
