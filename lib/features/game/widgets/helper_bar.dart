import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/economy/helper_item.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/widgets/helper_button.dart';
import 'package:tint_tangle/l10n/l10n.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';

/// Helpers under the board: restart, undo (with uses left; once they run
/// out it sells five more), extra bottle and hint. Each shows a count when
/// some are held, else its coin price, or an ad badge when the player is
/// short of coins and an ad is ready. The bloc decides what a press costs.
class HelperBar extends StatelessWidget {
  const HelperBar({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<LevelBloc>();
    final ads = context.read<AdsService>();
    final economy = context.read<EconomyCubit>();
    final coins = context.select<EconomyCubit, int>((c) => c.state);
    return BlocBuilder<LevelBloc, LevelPlayState>(
      builder: (context, s) => ListenableBuilder(
        // An ad finishing loading swaps price tags for ad badges; the ledger
        // changes held helper counts.
        listenable: Listenable.merge([ads.readiness, economy.ledger]),
        builder: (context, _) {
          final adReady = ads.isReady(AdPlacement.freeHelper);
          final ledger = economy.ledger;
          final heldBottles = ledger.itemCount(HelperItem.extraBottle);
          final heldHints = ledger.itemCount(HelperItem.hint);
          final heldPacks = ledger.itemCount(HelperItem.undoPack);
          final bottlePrice = s.helperPrice(HelperKind.extraBottle);
          final hintPrice = s.helperPrice(HelperKind.hint);
          final packPrice = s.helperPrice(HelperKind.undoPack);
          final bottleAffordable = heldBottles > 0 || coins >= bottlePrice;
          final hintAffordable = heldHints > 0 || coins >= hintPrice;
          final packAffordable = heldPacks > 0 || coins >= packPrice;
          // Out of free undos: the button sells five more.
          final sellUndos = s.canBuyUndos;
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
                    label: context.l10n.restart,
                    base: 'round_blue',
                    size: 52,
                    onPressed: () => bloc.add(const RestartPressed()),
                  ),
                  if (sellUndos)
                    HelperButton(
                      icon: 'icon_undo',
                      label: context.l10n.helperUndoPack,
                      count: heldPacks > 0 ? heldPacks : null,
                      price: heldPacks > 0 ? null : packPrice,
                      canAfford: packAffordable,
                      showAd: !packAffordable && adReady,
                      onPressed: () => bloc.add(const UndoPackPressed()),
                    )
                  else
                    HelperButton(
                      icon: 'icon_undo',
                      label: context.l10n.undo,
                      count: s.undosLeft,
                      onPressed: s.canUndo
                          ? () => bloc.add(const UndoPressed())
                          : null,
                    ),
                  HelperButton(
                    icon: 'icon_add_bottle',
                    label: context.l10n.helperExtraBottle,
                    base: 'round_green',
                    count: heldBottles > 0 ? heldBottles : null,
                    price: heldBottles > 0 ? null : bottlePrice,
                    canAfford: bottleAffordable,
                    showAd: !bottleAffordable && adReady,
                    onPressed: s.canAddBottle
                        ? () => bloc.add(const ExtraBottlePressed())
                        : null,
                  ),
                  HelperButton(
                    icon: 'icon_hint',
                    label: context.l10n.helperHint,
                    base: 'round_gold',
                    count: heldHints > 0 ? heldHints : null,
                    price: heldHints > 0 ? null : hintPrice,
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
