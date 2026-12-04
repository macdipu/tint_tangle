import 'package:flutter/widgets.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/features/daily/widgets/calendar_strip.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/economy/ledger_reason.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Opens the daily reward calendar: the week's 7 bottles on a shelf and a
/// Collect button. Completes when the popup closes.
///
/// The cubits are passed in (not read inside) so a claim started in the
/// popup can still pay out after the popup or the page under it is gone.
Future<void> showDailyRewardPopup(
  BuildContext context, {
  required DailyCubit daily,
  required EconomyCubit economy,
}) => showGamePopup<void>(
  context,
  title: 'Daily gift',
  closeLabel: 'Close daily gift',
  child: DailyRewardPopup(daily: daily, economy: economy),
);

/// Body of the daily reward popup. Collect claims today's stamp, pops the
/// bottle's cork, flies the coins to the coin counter on screen and closes.
class DailyRewardPopup extends StatefulWidget {
  const DailyRewardPopup({
    required this.daily,
    required this.economy,
    super.key,
  });

  final DailyCubit daily;
  final EconomyCubit economy;

  /// Cork pop before the coins take off.
  static const openDuration = Duration(milliseconds: 420);

  @override
  State<DailyRewardPopup> createState() => _DailyRewardPopupState();
}

class _DailyRewardPopupState extends State<DailyRewardPopup>
    with TickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
    value: 1,
  );
  late final AnimationController _open = AnimationController(
    vsync: this,
    duration: DailyRewardPopup.openDuration,
  );
  final GlobalKey _todayKey = GlobalKey(debugLabel: 'today bottle');

  // A snapshot: the strip should not jump to the next week mid-animation
  // when the claim lands.
  late final DailyState _start = widget.daily.state;
  late final bool _ready = _start.rewardAvailable;
  bool _claimed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _open.duration = GameMotion.duration(
      context,
      DailyRewardPopup.openDuration,
    );
    final breathe = _ready && !_claimed && !GameMotion.reduced(context);
    if (breathe && !_glow.isAnimating) {
      _glow.repeat(reverse: true);
    } else if (!breathe && _glow.isAnimating) {
      _glow
        ..stop()
        ..value = 1;
    }
  }

  @override
  void dispose() {
    _glow.dispose();
    _open.dispose();
    super.dispose();
  }

  Future<void> _collect() async {
    // Everything the payout needs is taken before the first await: the
    // stamp is saved by then, so the coins are paid even if the popup or
    // the menu closes meanwhile.
    final economy = widget.economy;
    final navigator = Navigator.of(context);
    final wait = GameMotion.duration(context, DailyRewardPopup.openDuration);
    final coins = await widget.daily.claimReward();
    if (coins <= 0) {
      if (mounted) navigator.pop();
      return;
    }
    if (!mounted) {
      await economy.earn(coins, reason: LedgerReason.dailyCalendar);
      return;
    }
    setState(() => _claimed = true);
    _glow
      ..stop()
      ..value = 0;
    _open.forward();
    // A plain timer, not the controller: it completes even if the popup
    // is torn down, so the coins below are always paid.
    await Future<void>.delayed(wait);

    Future<void>? flight;
    final box = mounted ? _todayKey.currentContext?.findRenderObject() : null;
    if (mounted && box is RenderBox && box.attached && box.hasSize) {
      // Fly first: the counter holds the amount back, then counts up as
      // each coin lands instead of jumping to the new balance.
      flight = RewardBurst.show(
        context,
        kind: RewardKind.coin,
        amount: coins,
        from: box.localToGlobal(Offset.zero) & box.size,
      );
    }
    await economy.earn(coins, reason: LedgerReason.dailyCalendar);
    if (flight != null) await flight;
    if (mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final count = _start.save.claimCount;
    final today = _ready ? count % DailyRules.calendarRewards.length : null;
    final stamps = DailyRules.calendarWeek(count, ready: _ready);
    if (_claimed && today != null) stamps[today] = CalendarStamp.claimed;
    final reward = _start.nextReward;
    final dayLabel = today == null
        ? 'See you tomorrow!'
        : 'Day ${today + 1} of ${DailyRules.calendarRewards.length}';
    return DefaultTextStyle(
      style: GameTextStyles.body,
      textAlign: TextAlign.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 4),
          Text(dayLabel, style: GameTextStyles.heading.copyWith(fontSize: 20)),
          const SizedBox(height: 10),
          CalendarStrip(
            stamps: stamps,
            todayIndex: today,
            todayKey: _todayKey,
            glow: _glow,
            open: _open,
          ),
          const SizedBox(height: 10),
          Text(
            'A gift every day. Missed days never reset it.',
            style: GameTextStyles.caption.copyWith(
              color: GameColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          GameButton(
            label: _ready && !_claimed ? 'Collect +$reward' : 'Collected',
            icon: 'icon_coin',
            variant: GameButtonVariant.gold,
            semanticLabel: _ready && !_claimed
                ? 'Collect $reward coins'
                : 'Collected',
            onPressed: _ready && !_claimed ? _collect : null,
          ),
        ],
      ),
    );
  }
}
