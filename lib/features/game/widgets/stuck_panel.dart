import 'package:flutter/widgets.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// "Out of moves?" sheet: the ways out of a stuck board. +Bottle shows its
/// coin price, or an ad badge when the player is short of coins and an ad
/// is ready; what a press costs is still decided by the bloc.
class StuckPanel extends StatelessWidget {
  const StuckPanel({
    required this.canUndo,
    required this.canAddBottle,
    required this.coins,
    required this.adReady,
    required this.onUndo,
    required this.onAddBottle,
    required this.onRestart,
    super.key,
  });

  final bool canUndo;
  final bool canAddBottle;
  final int coins;

  /// A free-helper ad is ready to play.
  final bool adReady;
  final VoidCallback onUndo;
  final VoidCallback onAddBottle;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final affordable = coins >= CoinRules.extraBottlePrice;
    final viaAd = !affordable && adReady;
    return GameSheet(
      title: 'Out of moves?',
      maxWidth: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'No pour left. Pick a way out:',
            textAlign: TextAlign.center,
            style: GameTextStyles.body,
          ),
          const SizedBox(height: 12),
          GameButton(
            label: 'Undo',
            icon: 'icon_undo',
            variant: GameButtonVariant.info,
            width: 260,
            onPressed: canUndo ? onUndo : null,
          ),
          const SizedBox(height: 8),
          GameButton(
            label: '+1 Bottle',
            icon: 'icon_add_bottle',
            width: 260,
            price: viaAd ? null : CoinRules.extraBottlePrice,
            canAfford: affordable,
            adBadge: viaAd,
            onPressed: canAddBottle ? onAddBottle : null,
          ),
          const SizedBox(height: 8),
          GameButton(
            label: 'Restart',
            icon: 'icon_restart',
            variant: GameButtonVariant.secondary,
            width: 260,
            onPressed: onRestart,
          ),
        ],
      ),
    );
  }
}
