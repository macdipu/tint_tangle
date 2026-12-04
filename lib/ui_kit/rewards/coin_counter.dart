import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_counter.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_kind.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_target.dart';

/// Coin balance for the HUD, menu top bar and store. Coins from a
/// `RewardBurst` fly into its icon and count up as they land.
class CoinCounter extends StatelessWidget {
  const CoinCounter({
    required this.value,
    this.label = 'Coins',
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
    kind: RewardKind.coin,
    value: value,
    label: label,
    target: target,
    iconSize: iconSize,
  );
}
