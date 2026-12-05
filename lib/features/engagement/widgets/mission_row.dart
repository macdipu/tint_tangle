import 'package:flutter/widgets.dart';
import 'package:tint_tangle/features/engagement/engagement_rules.dart';
import 'package:tint_tangle/features/engagement/engagement_save.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// One daily mission: what to do, a progress tube and its fixed reward.
class MissionRow extends StatelessWidget {
  const MissionRow({required this.mission, required this.onClaim, super.key});

  final Mission mission;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final coins = EngagementRules.missionCoins[mission.kind]!;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                EngagementRules.describe(mission),
                style: GameTextStyles.body,
              ),
              const SizedBox(height: 4),
              ProgressTube(
                value: mission.progress / mission.target,
                label: '${mission.progress}/${mission.target}',
                height: 22,
                fillOnAppear: false,
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        GameButton(
          label: mission.claimed ? 'Done' : '+$coins',
          variant: GameButtonVariant.gold,
          width: 110,
          semanticLabel: mission.claimed
              ? 'Mission done'
              : 'Claim $coins coins',
          onPressed: mission.claimable ? onClaim : null,
        ),
      ],
    );
  }
}
