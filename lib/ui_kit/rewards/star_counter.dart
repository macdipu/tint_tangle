import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_counter.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_kind.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_target.dart';

/// Star total for the menu top bar and level select. Stars from a
/// `RewardBurst` (win screen) fly into its icon and count up as they land.
class StarCounter extends StatelessWidget {
  const StarCounter({
    required this.value,
    this.label = 'Stars',
    this.target,
    this.iconSize = 32,
    super.key,
  });

  final int value;
  final String label;
  final RewardTarget? target;
  final double iconSize;

  @override
  Widget build(BuildContext context) => RewardCounter(
    kind: RewardKind.star,
    value: value,
    label: label,
    target: target,
    iconSize: iconSize,
  );
}
