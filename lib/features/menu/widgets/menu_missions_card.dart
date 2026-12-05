import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:tint_tangle/features/engagement/cubit/engagement_cubit.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/menu/widgets/daily_icon_card.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_art.dart';

/// Missions and chests as a card under the daily ones; it glows with a
/// count while rewards wait.
class MenuMissionsCard extends StatefulWidget {
  const MenuMissionsCard({super.key});

  @override
  State<MenuMissionsCard> createState() => _MenuMissionsCardState();
}

class _MenuMissionsCardState extends State<MenuMissionsCard> {
  @override
  void initState() {
    super.initState();
    unawaited(context.read<EngagementCubit>().load());
  }

  /// After the two tutorial levels, so the first screen stays simple.
  static const unlockLevel = 3;

  @override
  Widget build(BuildContext context) {
    final cleared = context.select<ProgressCubit, int>(
      (c) => c.state.nextLevel - 1,
    );
    final waiting = context.select<EngagementCubit, int>(
      (c) => c.state.waiting,
    );
    if (cleared < unlockLevel) return const SizedBox.shrink();
    return DailyIconCard(
      art: RewardArt.star,
      base: 'round_purple',
      title: 'Missions',
      status: waiting > 0 ? '$waiting ready' : 'Chests',
      glowing: waiting > 0,
      badge: waiting > 0 ? '$waiting' : null,
      semanticLabel: waiting > 0
          ? 'Missions and chests, $waiting rewards ready'
          : 'Missions and chests',
      onPressed: () => context.go('/missions'),
    );
  }
}
