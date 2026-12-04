import 'package:flutter/widgets.dart';
import 'package:tint_tangle/core/constants/palette.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/features/daily/widgets/calendar_bottle_painter.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// The 7-day reward calendar as potion bottles on a wooden shelf, each
/// with its coin reward under it.
///
/// Today's bottle (index [todayIndex]) gets [glow] and [open] and the
/// [todayKey], so rewards can fly from it; the others hold still.
class CalendarStrip extends StatelessWidget {
  const CalendarStrip({
    required this.stamps,
    required this.glow,
    required this.open,
    this.todayIndex,
    this.todayKey,
    super.key,
  });

  final List<CalendarStamp> stamps;
  final int? todayIndex;
  final Animation<double> glow;
  final Animation<double> open;
  final GlobalKey? todayKey;

  /// One potion colour per weekday, from the board palette.
  static const _colors = [
    0, // red
    1, // amber
    3, // green
    5, // sky
    7, // violet
    8, // magenta
    2, // yellow: the big day-7 gift
  ];

  static const _shelf = BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFB07A45), Color(0xFF7A4A24), Color(0xFF4A2A12)],
      stops: [0, 0.45, 1],
    ),
    borderRadius: BorderRadius.all(Radius.circular(4)),
    border: Border.fromBorderSide(
      BorderSide(color: GameColors.outline, width: 1.5),
    ),
    boxShadow: [
      BoxShadow(color: GameColors.shadow, offset: Offset(0, 3), blurRadius: 3),
    ],
  );

  static const _bottleHeight = 54.0;
  static const _shelfHeight = 10.0;

  static String _label(int day, CalendarStamp stamp, int reward) {
    final state = switch (stamp) {
      CalendarStamp.claimed => 'collected',
      CalendarStamp.today => 'ready today',
      CalendarStamp.upcoming => 'coming up',
    };
    return 'Day ${day + 1}, $reward coins, $state';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: _bottleHeight + _shelfHeight,
          child: Stack(
            children: [
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: _shelfHeight,
                child: DecoratedBox(decoration: _shelf),
              ),
              Positioned(
                left: 4,
                right: 4,
                top: 0,
                height: _bottleHeight + 2,
                child: Row(
                  children: [
                    for (var i = 0; i < stamps.length; i++)
                      Expanded(child: _bottle(i)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            for (var i = 0; i < stamps.length; i++) Expanded(child: _reward(i)),
          ],
        ),
      ],
    );
  }

  Widget _bottle(int i) {
    final stamp = stamps[i];
    final isToday = i == todayIndex;
    final reward = DailyRules.calendarRewards[i];
    return Semantics(
      label: _label(i, stamp, reward),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: CustomPaint(
          key: isToday ? todayKey : null,
          painter: CalendarBottlePainter(
            stamp: stamp,
            liquid: TintPalette.liquid[_colors[i % _colors.length]],
            glow: isToday ? glow : kAlwaysDismissedAnimation,
            open: isToday ? open : kAlwaysCompleteAnimation,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }

  Widget _reward(int i) {
    final stamp = stamps[i];
    final reward = DailyRules.calendarRewards[i];
    final color = switch (stamp) {
      CalendarStamp.today => GameColors.gold,
      CalendarStamp.claimed => GameColors.textSecondary,
      CalendarStamp.upcoming => GameColors.textMuted,
    };
    return ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          '+$reward',
          maxLines: 1,
          style: GameTextStyles.badge.copyWith(fontSize: 13, color: color),
        ),
      ),
    );
  }
}
