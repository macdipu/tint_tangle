import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/widgets/helper_button.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';

/// Helpers under the board: restart, undo (with uses left), extra bottle
/// and hint (with their coin price, or an ad badge when the player is short
/// of coins and an ad is ready). The bloc decides what a press costs.
class HelperBar extends StatelessWidget {
  const HelperBar({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<LevelBloc>();
    final ads = context.read<AdsService>();
    final coins = context.select<EconomyCubit, int>((c) => c.state);
    return BlocBuilder<LevelBloc, LevelPlayState>(
      builder: (context, s) => ListenableBuilder(
        // An ad finishing loading swaps price tags for ad badges.
        listenable: ads.readiness,
        builder: (context, _) {
          final adReady = ads.isReady(AdPlacement.freeHelper);
          final bottleAffordable = coins >= CoinRules.extraBottlePrice;
          final hintAffordable = coins >= CoinRules.hintPrice;
          return SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  HelperButton(
                    icon: 'icon_restart',
                    label: 'Restart',
                    base: 'round_blue',
                    size: 52,
                    onPressed: () => bloc.add(const RestartPressed()),
                  ),
                  HelperButton(
                    icon: 'icon_undo',
                    label: 'Undo',
                    count: s.undosLeft,
                    onPressed: s.canUndo
                        ? () => bloc.add(const UndoPressed())
                        : null,
                  ),
                  HelperButton(
                    icon: 'icon_add_bottle',
                    label: 'Extra bottle',
                    base: 'round_green',
                    price: CoinRules.extraBottlePrice,
                    canAfford: bottleAffordable,
                    showAd: !bottleAffordable && adReady,
                    onPressed: s.canAddBottle
                        ? () => bloc.add(const ExtraBottlePressed())
                        : null,
                  ),
                  HelperButton(
                    icon: 'icon_hint',
                    label: 'Hint',
                    base: 'round_gold',
                    price: CoinRules.hintPrice,
                    canAfford: hintAffordable,
                    showAd: !hintAffordable && adReady,
                    onPressed:
                        s.status == LevelStatus.animating ||
                            s.isWon ||
                            s.hint != null
                        ? null
                        : () => bloc.add(const HintPressed()),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
