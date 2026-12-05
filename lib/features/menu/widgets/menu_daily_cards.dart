import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:tint_tangle/data/repositories/tips_repository.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/features/daily/widgets/daily_reward_popup.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/menu/widgets/daily_countdown.dart';
import 'package:tint_tangle/features/menu/widgets/daily_icon_card.dart';
import 'package:tint_tangle/features/menu/widgets/menu_streak.dart';
import 'package:tint_tangle/features/reminders/reminder_ask.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/services/notifications/reminder_service.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_art.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Daily gift (calendar stamp) and Daily Challenge as glowing cards down the
/// left of the lab, each shown once its unlock level is cleared.
///
/// Ready cards glow; collected or done ones grey out and count down to
/// midnight. When the day turns while the menu is open, the daily state is
/// reloaded so the cards light up again without leaving the screen.
///
/// The gift card opens the reward calendar popup, which also opens by
/// itself once a day when a stamp is ready and the menu is on top. The
/// first time the gift unlocks, a one-time tip explains it. After level 10,
/// on a visit with no gift popup, the reminder opt-in asks once.
class MenuDailyCards extends StatefulWidget {
  const MenuDailyCards({this.clock = DateTime.now, super.key});

  /// Wall clock for the countdown; tests pass a fixed one.
  final DateTime Function() clock;

  /// [TipsRepository] id of the one-time "daily unlocked" tip.
  static const unlockTip = 'daily_unlock';

  @override
  State<MenuDailyCards> createState() => _MenuDailyCardsState();
}

class _MenuDailyCardsState extends State<MenuDailyCards> {
  // Minute resolution on screen, so a slow tick is plenty.
  static const _tick = Duration(seconds: 30);

  Timer? _timer;
  int _reloadedFor = 0;
  bool _popupOpen = false;

  /// One popup per menu visit: the reminder question never follows the gift.
  bool _giftShown = false;
  bool _checkScheduled = false;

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

  /// Runs after each build: state can arrive late (cubits load async, the
  /// day turns, the player comes back from another page), so the auto
  /// popup and the tip are checked whenever the cards rebuild.
  void _scheduleCheck() {
    if (_checkScheduled) return;
    _checkScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkScheduled = false;
      _checkArrivals();
    });
  }

  void _checkArrivals() {
    if (!mounted || _popupOpen) return;
    // Only over the menu itself, never over a page pushed on top of it.
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final cleared = context.read<ProgressCubit>().state.nextLevel - 1;
    if (cleared < DailyRules.calendarUnlockLevel) return;
    final daily = context.read<DailyCubit>().state;
    if (daily.todayKey == 0) return;

    final tips = context.read<TipsRepository>();
    if (!tips.seen(MenuDailyCards.unlockTip) &&
        GameToast.show(
          context,
          message: 'Daily gift unlocked! Collect free coins once a day.',
          duration: const Duration(seconds: 4),
        )) {
      unawaited(tips.markSeen(MenuDailyCards.unlockTip));
    }
    if (daily.calendarPopupDue) {
      unawaited(_openGift());
    } else if (!_giftShown &&
        cleared >= ReminderAsk.afterLevel &&
        !tips.seen(ReminderAsk.tip) &&
        !context.read<SettingsCubit>().state.remindersOn) {
      unawaited(_askReminders());
    }
  }

  Future<void> _askReminders() async {
    if (_popupOpen) return;
    _popupOpen = true;
    final tips = context.read<TipsRepository>();
    final settings = context.read<SettingsCubit>();
    final service = context.read<ReminderService>();
    // Marked first: the question is asked once, whatever the answer.
    await tips.markSeen(ReminderAsk.tip);
    if (mounted && await ReminderAsk.show(context)) {
      await ReminderAsk.enable(settings, service);
    }
    _popupOpen = false;
  }

  Future<void> _openGift() async {
    if (_popupOpen) return;
    _popupOpen = true;
    _giftShown = true;
    final daily = context.read<DailyCubit>();
    final economy = context.read<EconomyCubit>();
    // Saved before the popup shows, so it cannot race a claim's save.
    await daily.markCalendarShown();
    if (mounted) {
      await showDailyRewardPopup(context, daily: daily, economy: economy);
    }
    _popupOpen = false;
  }

  @override
  Widget build(BuildContext context) {
    final cleared = context.select<ProgressCubit, int>(
      (c) => c.state.nextLevel - 1,
    );
    final daily = context.watch<DailyCubit>().state;
    // Depending on it rebuilds the cards (and re-runs the checks) when the
    // menu comes back on top.
    final onTop = ModalRoute.isCurrentOf(context) ?? true;
    final showGift = cleared >= DailyRules.calendarUnlockLevel;
    final showChallenge = cleared >= DailyRules.challengeUnlockLevel;
    if (!showGift && !showChallenge) return const SizedBox.shrink();
    if (onTop) _scheduleCheck();

    final wait = DailyCountdown.label(
      DailyCountdown.untilTomorrow(widget.clock()),
    );
    final giftReady = daily.rewardAvailable;
    final challengeReady = !daily.challengeDone;
    final streak = MenuStreak.days(
      daily,
      freezes: context.read<EconomyCubit>().ledger.itemCount(
        HelperItem.streakFreeze,
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showGift)
          DailyIconCard(
            art: RewardArt.coin,
            title: 'Daily gift',
            status: giftReady ? '+${daily.nextReward}' : wait,
            glowing: giftReady,
            badge: giftReady ? '!' : null,
            semanticLabel: giftReady
                ? 'Open daily gift, ${daily.nextReward} coins'
                : 'Daily gift collected, next in $wait',
            onPressed: giftReady ? _openGift : null,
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
                      '${DailyRules.challengeReward} coins, '
                      '$streak day streak'
                : 'Daily Challenge done, next in $wait, '
                      '$streak day streak',
            onPressed: challengeReady ? () => context.go('/daily') : null,
            footer: StreakFlame(
              days: streak,
              size: 18,
              label: 'Challenge streak',
            ),
          ),
      ],
    );
  }
}
