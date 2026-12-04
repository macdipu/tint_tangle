import 'package:flutter/widgets.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// "Out of moves?" sheet: the ways out of a stuck board. +Bottle shows its
/// coin price, or an ad badge when the player is short of coins and an ad
/// is ready; what a press costs is still decided by the bloc.
///
/// [StuckPanel.circling] is the softer version for a player going round in
/// circles: same ways out, plus a close X to keep trying.
class StuckPanel extends StatelessWidget {
  const StuckPanel({
    required this.canUndo,
    required this.canAddBottle,
    required this.coins,
    required this.adReady,
    required this.onUndo,
    required this.onAddBottle,
    required this.onRestart,
    this.title = 'Out of moves?',
    this.message = 'No pour left. Pick a way out:',
    this.onClose,
    super.key,
  });

  const StuckPanel.circling({
    required this.canUndo,
    required this.canAddBottle,
    required this.coins,
    required this.adReady,
    required this.onUndo,
    required this.onAddBottle,
    required this.onRestart,
    required VoidCallback this.onClose,
    super.key,
  }) : title = 'Going in circles?',
       message = 'Same spots again. Try another way:';

  final bool canUndo;
  final bool canAddBottle;
  final int coins;

  /// A free-helper ad is ready to play.
  final bool adReady;
  final VoidCallback onUndo;
  final VoidCallback onAddBottle;
  final VoidCallback onRestart;
  final String title;
  final String message;

  /// Shows a close X that calls this (the player wants to keep trying).
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final affordable = coins >= CoinRules.extraBottlePrice;
    final viaAd = !affordable && adReady;
    return GameSheet(
      title: title,
      maxWidth: 420,
      showClose: onClose != null,
      onClose: onClose,
      closeLabel: 'Keep trying',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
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
