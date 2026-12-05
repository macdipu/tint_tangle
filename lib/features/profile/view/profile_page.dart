import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/engagement/cubit/engagement_cubit.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/menu/widgets/menu_streak.dart';
import 'package:tint_tangle/features/potion_shop/cubit/potion_shop_cubit.dart';
import 'package:tint_tangle/features/profile/profile_stats.dart';
import 'package:tint_tangle/features/profile/view/profile_view.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// The player's stats, gathered from the cubits that own each number.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  @override
  void initState() {
    super.initState();
    // Both load lazily; the page may be the first to need them.
    unawaited(context.read<EngagementCubit>().load());
    unawaited(context.read<PotionShopCubit>().load());
  }

  @override
  Widget build(BuildContext context) {
    final economy = context.watch<EconomyCubit>();
    final ledger = economy.ledger;
    final daily = context.watch<DailyCubit>().state;
    final stats = ProfileStats.from(
      stars: context.watch<ProgressCubit>().state.stars,
      engagement: context.watch<EngagementCubit>().state.save,
      economy: ledger.save,
      dailyStreak: MenuStreak.days(
        daily,
        freezes: ledger.itemCount(HelperItem.streakFreeze),
      ),
      giftsCollected: daily.save.claimCount,
      daysPlayed: context.watch<PotionShopCubit>().state.familiar.daysPlayed,
    );
    return GameScreen(
      title: 'Profile',
      onBack: () => context.go('/'),
      trailing: [CoinCounter(value: economy.state)],
      child: ProfileView(stats: stats),
    );
  }
}
