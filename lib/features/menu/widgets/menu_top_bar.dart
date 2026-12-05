import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/menu/widgets/menu_streak.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Coins, stars and the challenge streak across the top of the menu. The
/// coin counter is where daily reward coins fly to.
class MenuTopBar extends StatelessWidget {
  const MenuTopBar({super.key});

  @override
  Widget build(BuildContext context) {
    final coins = context.watch<EconomyCubit>().state;
    final stars = context.select<ProgressCubit, int>((c) => c.state.totalStars);
    final freezes = context.read<EconomyCubit>().ledger.itemCount(
      HelperItem.streakFreeze,
    );
    final streak = context.select<DailyCubit, int>(
      (c) => MenuStreak.days(c.state, freezes: freezes),
    );
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        CoinCounter(value: coins, iconSize: 30),
        // Stars open the Profile page: the menu has no room for another
        // side button on small phones.
        GamePressable(
          semanticLabel: 'Profile, $stars stars',
          onPressed: () => context.go('/profile'),
          child: StarCounter(value: stars, iconSize: 30),
        ),
        _FlameCapsule(days: streak),
      ],
    );
  }
}

/// The kit flame has no capsule of its own; this one matches the counters
/// beside it so the bar reads as one row of game gauges.
class _FlameCapsule extends StatelessWidget {
  const _FlameCapsule({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(3, 3, 14, 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF45207A), Color(0xFF1E0838)],
        ),
        border: Border.all(color: GameColors.brass, width: 2),
        boxShadow: const [
          BoxShadow(
            color: GameColors.shadow,
            offset: Offset(1, 3),
            blurRadius: 3,
          ),
        ],
      ),
      child: StreakFlame(days: days, size: 30),
    );
  }
}
