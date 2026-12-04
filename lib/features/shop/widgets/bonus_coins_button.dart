import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/economy/ledger_reason.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/services/ads/interstitial_policy.dart';
import 'package:tint_tangle/services/analytics/analytics_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Optional rewarded ad for a few coins, capped per day. Hidden when no ad
/// is ready; the store works fine without it. Coins fly to the counter.
class BonusCoinsButton extends StatefulWidget {
  const BonusCoinsButton({super.key});

  @override
  State<BonusCoinsButton> createState() => _BonusCoinsButtonState();
}

class _BonusCoinsButtonState extends State<BonusCoinsButton> {
  final GlobalKey _button = GlobalKey();

  Rect? _buttonRect() {
    final box = _button.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _watch() async {
    final ads = context.read<AdsService>();
    final daily = context.read<DailyCubit>();
    final economy = context.read<EconomyCubit>();
    final analytics = context.read<AnalyticsService>();
    final policy = context.read<InterstitialPolicy>();
    if (!await ads.showRewarded(AdPlacement.bonusCoins)) return;
    policy.rewardedShown();
    unawaited(
      analytics.log(AnalyticsEvents.rewardedAd, {'placement': 'bonus_coins'}),
    );
    // Taken now: the button hides once the last daily ad is claimed.
    final from = mounted ? _buttonRect() : null;
    final amount = await daily.claimBonusAd();
    if (mounted && from != null) {
      // Started before the balance changes, so the counter holds the new
      // coins back and counts them up as they land.
      unawaited(
        RewardBurst.show(
          context,
          kind: RewardKind.coin,
          amount: amount,
          from: from,
        ),
      );
    }
    await economy.earn(amount, reason: LedgerReason.rewardedAd);
  }

  @override
  Widget build(BuildContext context) {
    final ads = context.read<AdsService>();
    return ListenableBuilder(
      listenable: ads.readiness,
      builder: (context, _) => BlocBuilder<DailyCubit, DailyState>(
        builder: (context, daily) {
          final left = daily.bonusAdsLeft;
          final ready = left > 0 && ads.isReady(AdPlacement.bonusCoins);
          if (!ready) return const SizedBox.shrink();
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GameButton(
                key: _button,
                label: '+${DailyRules.bonusAdCoins}',
                icon: 'icon_coin',
                variant: GameButtonVariant.info,
                adBadge: true,
                semanticLabel:
                    'Watch an ad for ${DailyRules.bonusAdCoins} coins',
                onPressed: _watch,
              ),
              const SizedBox(height: 4),
              Text('$left left today', style: GameTextStyles.caption),
            ],
          );
        },
      ),
    );
  }
}
