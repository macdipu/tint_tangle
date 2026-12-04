import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/menu/widgets/daily_countdown.dart';
import 'package:tint_tangle/features/menu/widgets/daily_icon_card.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_art.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Daily gift (calendar stamp) and Daily Challenge as glowing cards down the
/// left of the lab, each shown once its unlock level is cleared.
///
/// Ready cards glow; collected or done ones grey out and count down to
/// midnight. When the day turns while the menu is open, the daily state is
/// reloaded so the cards light up again without leaving the screen.
class MenuDailyCards extends StatefulWidget {
  const MenuDailyCards({this.clock = DateTime.now, super.key});

  /// Wall clock for the countdown; tests pass a fixed one.
  final DateTime Function() clock;

  @override
  State<MenuDailyCards> createState() => _MenuDailyCardsState();
}

class _MenuDailyCardsState extends State<MenuDailyCards> {
  // Minute resolution on screen, so a slow tick is plenty.
  static const _tick = Duration(seconds: 30);

  final GlobalKey _giftKey = GlobalKey(debugLabel: 'daily gift');
  Timer? _timer;
  int _reloadedFor = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_tick, (_) => _onTick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onTick() {
    if (!mounted) return;
    final daily = context.read<DailyCubit>();
    final today = DailyRules.dateKey(widget.clock());
    final loaded = daily.state.todayKey;
    if (loaded != 0 && today > loaded && _reloadedFor != today) {
      _reloadedFor = today;
      unawaited(daily.load());
    }
    setState(() {});
  }

  Future<void> _collectGift() async {
    // Read the economy before the await: the claim is saved by then, so the
    // coins must be paid even if the menu closed in the meantime.
    final economy = context.read<EconomyCubit>();
    final coins = await context.read<DailyCubit>().claimReward();
    if (!mounted) {
      await economy.earn(coins);
      return;
    }
    if (coins > 0) {
      final box = _giftKey.currentContext?.findRenderObject();
      if (box is RenderBox && box.hasSize) {
        // Fly first: the counter holds the amount back, then counts up as
        // each coin lands instead of jumping to the new balance.
        unawaited(
          RewardBurst.show(
            context,
            kind: RewardKind.coin,
            amount: coins,
            from: box.localToGlobal(Offset.zero) & box.size,
          ),
        );
      }
    }
    await economy.earn(coins);
  }

  @override
  Widget build(BuildContext context) {
    final cleared = context.select<ProgressCubit, int>(
      (c) => c.state.nextLevel - 1,
    );
    final daily = context.watch<DailyCubit>().state;
    final showGift = cleared >= DailyRules.calendarUnlockLevel;
    final showChallenge = cleared >= DailyRules.challengeUnlockLevel;
    if (!showGift && !showChallenge) return const SizedBox.shrink();

    final wait = DailyCountdown.label(
      DailyCountdown.untilTomorrow(widget.clock()),
    );
    final giftReady = daily.rewardAvailable;
    final challengeReady = !daily.challengeDone;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showGift)
          DailyIconCard(
            key: _giftKey,
            art: RewardArt.coin,
            title: 'Daily gift',
            status: giftReady ? '+${daily.nextReward}' : wait,
            glowing: giftReady,
            badge: giftReady ? '!' : null,
            semanticLabel: giftReady
                ? 'Collect daily gift, ${daily.nextReward} coins'
                : 'Daily gift collected, next in $wait',
            onPressed: giftReady ? _collectGift : null,
          ),
        if (showGift && showChallenge) const SizedBox(height: 14),
        if (showChallenge)
          DailyIconCard(
            art: RewardArt.flame,
            base: 'round_blue',
            title: 'Challenge',
            status: challengeReady ? '+${DailyRules.challengeReward}' : wait,
            glowing: challengeReady,
            badge: challengeReady ? '!' : null,
            semanticLabel: challengeReady
                ? 'Play Daily Challenge, '
                      '${DailyRules.challengeReward} coins'
                : 'Daily Challenge done, next in $wait',
            onPressed: challengeReady ? () => context.go('/daily') : null,
          ),
      ],
    );
  }
}
