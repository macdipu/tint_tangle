import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/core/constants/palette.dart';
import 'package:tint_tangle/data/repositories/cosmetics_repository.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/shop/cosmetics.dart';
import 'package:tint_tangle/features/shop/cubit/cosmetics_cubit.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/services/ads/interstitial_policy.dart';
import 'package:tint_tangle/services/analytics/analytics_service.dart';

/// Spend coins on backgrounds. More item types arrive with later updates.
class ShopPage extends StatelessWidget {
  const ShopPage({super.key});

  @override
  Widget build(BuildContext context) {
    final coins = context.select<EconomyCubit, int>((c) => c.state);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shop'),
        backgroundColor: Colors.transparent,
        leading: BackButton(onPressed: () => context.go('/')),
        actions: [
          Image.asset('assets/images/icons/icon_coin.png', width: 28),
          const SizedBox(width: 6),
          Text(
            '$coins',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Column(
        children: [
          const _BonusCoinsBar(),
          const _CalmHourBar(),
          Expanded(child: _backgrounds(coins)),
        ],
      ),
    );
  }

  Widget _backgrounds(int coins) {
    return BlocBuilder<CosmeticsCubit, CosmeticsSave>(
      builder: (context, save) {
        return GridView.count(
          padding: const EdgeInsets.all(16),
          crossAxisCount: 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 0.62,
          children: [
            for (final item in Cosmetics.backgrounds)
              _BackgroundCard(
                item: item,
                owned: save.ownedBackgrounds.contains(item.id),
                equipped: save.background == item.id,
                coins: coins,
              ),
          ],
        );
      },
    );
  }
}

/// Calm Hour: no between-level ads for 60 minutes, paid with coins.
class _CalmHourBar extends StatefulWidget {
  const _CalmHourBar();

  @override
  State<_CalmHourBar> createState() => _CalmHourBarState();
}

class _CalmHourBarState extends State<_CalmHourBar> {
  Future<void> _buy() async {
    final policy = context.read<InterstitialPolicy>();
    final economy = context.read<EconomyCubit>();
    final messenger = ScaffoldMessenger.of(context);
    if (await economy.trySpend(CoinRules.calmHourPrice)) {
      await policy.startCalm();
      if (mounted) setState(() {});
    } else {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Not enough coins')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final policy = context.read<InterstitialPolicy>();
    final active = policy.calmActive;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: FilledButton.tonalIcon(
        onPressed: active ? null : _buy,
        icon: const Icon(Icons.spa),
        label: Text(
          active
              ? 'Calm Hour on: ${policy.calmMinutesLeft} min left'
              : 'Calm Hour: no ad breaks, 60 min '
                    '(${CoinRules.calmHourPrice})',
        ),
      ),
    );
  }
}

/// Optional rewarded ad for a few coins, capped per day. Hidden when no ad
/// is ready; the shop works fine without it.
class _BonusCoinsBar extends StatelessWidget {
  const _BonusCoinsBar();

  Future<void> _watch(BuildContext context) async {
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
    await economy.earn(await daily.claimBonusAd());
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
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: FilledButton.icon(
              onPressed: () => _watch(context),
              icon: Image.asset('assets/images/icons/icon_coin.png', width: 20),
              label: Text(
                'Watch ad: +${DailyRules.bonusAdCoins} coins  '
                '($left left today)',
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BackgroundCard extends StatelessWidget {
  const _BackgroundCard({
    required this.item,
    required this.owned,
    required this.equipped,
    required this.coins,
  });

  final BackgroundItem item;
  final bool owned;
  final bool equipped;
  final int coins;

  Future<void> _onPressed(BuildContext context) async {
    final cosmetics = context.read<CosmeticsCubit>();
    final messenger = ScaffoldMessenger.of(context);
    if (owned) {
      await cosmetics.equip(item);
    } else if (!await cosmetics.buy(item)) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Not enough coins')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = equipped
        ? 'Equipped'
        : owned
        ? 'Equip'
        : '${item.price}';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(16),
        border: equipped
            ? Border.all(color: TintPalette.uiGreen, width: 3)
            : null,
      ),
      child: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(14),
              ),
              child: Image.asset(
                item.asset,
                fit: BoxFit.cover,
                width: double.infinity,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                Text(
                  item.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                FilledButton(
                  onPressed: equipped ? null : () => _onPressed(context),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!owned) ...[
                        Image.asset(
                          'assets/images/icons/icon_coin.png',
                          width: 18,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Text(label),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
