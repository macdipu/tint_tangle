import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/economy/ledger_reason.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/services/ads/interstitial_policy.dart';
import 'package:tint_tangle/services/analytics/analytics_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// After an order is served: the coins it paid, and an optional rewarded ad
/// that pays them once more. The ad is never needed and the reward comes
/// only when it was watched to the end.
Future<void> showOrderServed(BuildContext context, {required int coins}) =>
    showGamePopup<void>(
      context,
      title: 'Order served!',
      child: _OrderServed(coins: coins),
    );

class _OrderServed extends StatefulWidget {
  const _OrderServed({required this.coins});

  final int coins;

  @override
  State<_OrderServed> createState() => _OrderServedState();
}

class _OrderServedState extends State<_OrderServed> {
  bool _busy = false;

  Future<void> _double() async {
    if (_busy) return;
    setState(() => _busy = true);
    final ads = context.read<AdsService>();
    final economy = context.read<EconomyCubit>();
    final policy = context.read<InterstitialPolicy>();
    final analytics = context.read<AnalyticsService>();
    final navigator = Navigator.of(context);
    final watched = await ads.showRewarded(AdPlacement.doubleOrder);
    if (watched) {
      policy.rewardedShown();
      unawaited(
        analytics.log(AnalyticsEvents.rewardedAd, {
          'placement': 'double_order',
        }),
      );
      await economy.earn(widget.coins, reason: LedgerReason.doubleOrder);
      navigator.pop();
      return;
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final ads = context.read<AdsService>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('+${widget.coins} coins', style: GameTextStyles.counter),
        const SizedBox(height: 14),
        ListenableBuilder(
          listenable: ads.readiness,
          builder: (context, _) => ads.isReady(AdPlacement.doubleOrder)
              ? Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GameButton(
                    label: 'Double it',
                    variant: GameButtonVariant.gold,
                    adBadge: true,
                    width: 220,
                    semanticLabel: 'Watch an ad to double the coins',
                    onPressed: _busy ? null : _double,
                  ),
                )
              : const SizedBox.shrink(),
        ),
        GameButton(
          label: 'Collect',
          width: 220,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
