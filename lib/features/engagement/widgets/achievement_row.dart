import 'package:flutter/widgets.dart';
import 'package:tint_tangle/features/engagement/achievement.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// One achievement: the goal, how far along, and its fixed reward.
class AchievementRow extends StatelessWidget {
  const AchievementRow({
    required this.achievement,
    required this.stats,
    required this.claimed,
    required this.onClaim,
    super.key,
  });

  final Achievement achievement;
  final AchievementStats stats;
  final bool claimed;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final a = achievement;
    final progress = a.progress(stats);
    final ready = a.done(stats) && !claimed;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(a.title, style: GameTextStyles.body),
              const SizedBox(height: 4),
              ProgressTube(
                value: progress / a.target,
                label: '$progress/${a.target}',
                height: 22,
                fillOnAppear: false,
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        GameButton(
          label: claimed ? 'Done' : '+${a.coins}',
          variant: GameButtonVariant.gold,
          width: 110,
          semanticLabel: claimed
              ? '${a.title}, done'
              : 'Claim ${a.coins} coins for ${a.title}',
          onPressed: ready ? onClaim : null,
        ),
      ],
    );
  }
}
