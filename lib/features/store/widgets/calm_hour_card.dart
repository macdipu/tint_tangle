import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/economy/economy_save.dart';
import 'package:tint_tangle/features/economy/ledger_reason.dart';
import 'package:tint_tangle/features/store/widgets/buy_confirm_popup.dart';
import 'package:tint_tangle/services/ads/interstitial_policy.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Ad breaks off for a while, paid with coins: Calm Hour (60 minutes) or
/// Calm Day (24 hours). Only one pass runs at a time and none stacks, so
/// coins never buy more than 24 hours ahead (design D9). While one runs
/// the card shows the time left instead of the prices.
class CalmHourCard extends StatefulWidget {
  const CalmHourCard({required this.coins, super.key});

  /// Current balance, so prices turn red before they are tapped.
  final int coins;

  @override
  State<CalmHourCard> createState() => _CalmHourCardState();
}

class _CalmHourCardState extends State<CalmHourCard> {
  Future<void> _buy({required bool day}) async {
    final policy = context.read<InterstitialPolicy>();
    final economy = context.read<EconomyCubit>();
    final price = day ? CoinRules.calmDayPrice : CoinRules.calmHourPrice;
    if (policy.calmActive) return;
    if (economy.state < price) {
      _notEnough();
      return;
    }
    final yes = await showBuyConfirm(
      context,
      title: day ? 'Calm Day' : 'Calm Hour',
      message: day
          ? 'No ad breaks between levels for 24 hours.'
          : 'No ad breaks between levels for 60 minutes.',
      price: price,
    );
    if (!yes || !mounted) return;
    // One ledger write: the coins and the pass can never come apart.
    final bought = await economy.ledger.buyEntitlement(
      day ? EconomySave.noInterstitialsDay : EconomySave.noInterstitials,
      price: price,
      untilMillis: day ? policy.calmDayEndMillis() : policy.calmEndMillis(),
      reason: day ? LedgerReason.calmDay : LedgerReason.calmHour,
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

  String _left(int minutes) =>
      minutes >= 60 ? '${minutes ~/ 60} h ${minutes % 60} min' : '$minutes min';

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
                ? 'Brewing in peace: ${_left(policy.calmMinutesLeft)} left'
                : 'No ad breaks between levels for a while.',
            textAlign: TextAlign.center,
            style: GameTextStyles.body,
          ),
          const SizedBox(height: 10),
          if (active)
            const GameBadge(
              text: 'Ad breaks off',
              color: GameColors.success,
              height: 26,
            )
          else
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                GameButton(
                  label: '1 hour',
                  variant: GameButtonVariant.gold,
                  price: CoinRules.calmHourPrice,
                  canAfford: widget.coins >= CoinRules.calmHourPrice,
                  width: 170,
                  semanticLabel: 'Start Calm Hour',
                  onPressed: () => _buy(day: false),
                ),
                GameButton(
                  label: '24 hours',
                  variant: GameButtonVariant.gold,
                  price: CoinRules.calmDayPrice,
                  canAfford: widget.coins >= CoinRules.calmDayPrice,
                  width: 170,
                  semanticLabel: 'Start Calm Day',
                  onPressed: () => _buy(day: true),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
