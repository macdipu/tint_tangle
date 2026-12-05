import 'package:flutter/widgets.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/l10n/l10n.dart';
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
    this.onClose,
    this.bottlePrice,
    super.key,
  }) : circling = false;

  const StuckPanel.circling({
    required this.canUndo,
    required this.canAddBottle,
    required this.coins,
    required this.adReady,
    required this.onUndo,
    required this.onAddBottle,
    required this.onRestart,
    required VoidCallback this.onClose,
    this.bottlePrice,
    super.key,
  }) : circling = true;

  final bool canUndo;
  final bool canAddBottle;
  final int coins;

  /// A free-helper ad is ready to play.
  final bool adReady;
  final VoidCallback onUndo;
  final VoidCallback onAddBottle;
  final VoidCallback onRestart;

  /// The softer "going in circles" wording instead of "out of moves".
  final bool circling;

  /// Shows a close X that calls this (the player wants to keep trying).
  final VoidCallback? onClose;

  /// What a bottle costs now in this level; the base price when null.
  final int? bottlePrice;

  @override
  Widget build(BuildContext context) {
    final price = bottlePrice ?? CoinRules.extraBottlePrice;
    final affordable = coins >= price;
    final viaAd = !affordable && adReady;
    final l10n = context.l10n;
    return GameSheet(
      title: circling ? l10n.circlingTitle : l10n.stuckTitle,
      maxWidth: 420,
      showClose: onClose != null,
      onClose: onClose,
      closeLabel: l10n.keepTrying,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            circling ? l10n.circlingBody : l10n.stuckBody,
            textAlign: TextAlign.center,
            style: GameTextStyles.body,
          ),
          const SizedBox(height: 12),
          GameButton(
            label: l10n.undo,
            icon: 'icon_undo',
            variant: GameButtonVariant.info,
            width: 260,
            onPressed: canUndo ? onUndo : null,
          ),
          const SizedBox(height: 8),
          GameButton(
            label: l10n.stuckAddBottle,
            icon: 'icon_add_bottle',
            width: 260,
            price: viaAd ? null : price,
            canAfford: affordable,
            adBadge: viaAd,
            onPressed: canAddBottle ? onAddBottle : null,
          ),
          const SizedBox(height: 8),
          GameButton(
            label: l10n.restart,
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
