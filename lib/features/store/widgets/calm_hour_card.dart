import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/economy/economy_save.dart';
import 'package:tint_tangle/features/economy/ledger_reason.dart';
import 'package:tint_tangle/features/store/widgets/buy_confirm_popup.dart';
import 'package:tint_tangle/services/ads/interstitial_policy.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Calm Hour: no between-level ads for 60 minutes, paid with coins. While it
/// runs the card shows the minutes left instead of the price.
class CalmHourCard extends StatefulWidget {
  const CalmHourCard({required this.coins, super.key});

  /// Current balance, so the price turns red before it is tapped.
  final int coins;

  @override
  State<CalmHourCard> createState() => _CalmHourCardState();
}

class _CalmHourCardState extends State<CalmHourCard> {
  static int get _price => CoinRules.calmHourPrice;

  Future<void> _buy() async {
    final policy = context.read<InterstitialPolicy>();
    final economy = context.read<EconomyCubit>();
    if (economy.state < _price) {
      _notEnough();
      return;
    }
    final yes = await showBuyConfirm(
      context,
      title: 'Calm Hour',
      message: 'No ad breaks between levels for 60 minutes.',
      price: _price,
    );
    if (!yes) return;
    // One ledger write: the coins and the pass can never come apart.
    final bought = await economy.ledger.buyEntitlement(
      EconomySave.noInterstitials,
      price: _price,
      untilMillis: policy.calmEndMillis(),
      reason: LedgerReason.calmHour,
    );
    if (bought) {
      if (mounted) setState(() {});
    } else if (mounted) {
      _notEnough();
    }
  }

  void _notEnough() => GameToast.show(
    context,
    message: 'Not enough coins',
    icon: GameToastIcon.coin,
  );

  @override
  Widget build(BuildContext context) {
    final policy = context.read<InterstitialPolicy>();
    final active = policy.calmActive;
    return GamePanel(
      title: 'Calm Hour',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            active
                ? 'Brewing in peace: ${policy.calmMinutesLeft} min left'
                : 'No ad breaks between levels for 60 minutes.',
            textAlign: TextAlign.center,
            style: GameTextStyles.body,
          ),
          const SizedBox(height: 10),
          if (active)
            const GameBadge(
              text: 'Calm Hour on',
              color: GameColors.success,
              height: 26,
            )
          else
            GameButton(
              label: 'Start',
              variant: GameButtonVariant.gold,
              price: _price,
              canAfford: widget.coins >= _price,
              width: 200,
              onPressed: _buy,
            ),
        ],
      ),
    );
  }
}
