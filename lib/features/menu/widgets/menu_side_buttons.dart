import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:tint_tangle/data/repositories/tips_repository.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/store/catalog/catalog.dart';
import 'package:tint_tangle/features/store/store_nudge.dart';
import 'package:tint_tangle/features/updates/update_status.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Round buttons down the right side of the lab: Potion Shop, Store, Levels,
/// Settings.
class MenuSideButtons extends StatelessWidget {
  const MenuSideButtons({super.key});

  /// Looks the player can buy now and has not seen in the Store yet.
  int _newLooks(BuildContext context) {
    // Depending on the route rebuilds this when the menu is back on top,
    // so looks seen in the Store clear the badge.
    ModalRoute.isCurrentOf(context);
    context.watch<EconomyCubit>();
    final cleared = context.select<ProgressCubit, int>(
      (c) => c.state.nextLevel - 1,
    );
    final tips = context.read<TipsRepository>();
    return StoreNudge.affordable(
      context.read<Catalog>(),
      context.read<EconomyCubit>().ledger.save,
      clearedLevel: cleared,
    ).where((i) => !tips.seen('${StoreNudge.seenPrefix}${i.id}')).length;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Captioned(
          caption: 'Potions',
          child: RoundIconButton(
            icon: 'icon_add_bottle',
            base: 'round_green',
            semanticLabel: 'Potion Shop',
            size: 60,
            onPressed: () => context.go('/potions'),
          ),
        ),
        const SizedBox(height: 14),
        _Captioned(
          caption: 'Store',
          child: RoundIconButton(
            icon: 'icon_coin',
            base: 'round_gold',
            badge: _newLooks(context) > 0 ? '!' : null,
            semanticLabel: _newLooks(context) > 0
                ? 'Store, new looks you can buy'
                : 'Store',
            size: 60,
            onPressed: () => context.go('/shop'),
          ),
        ),
        const SizedBox(height: 14),
        _Captioned(
          caption: 'Levels',
          child: RoundIconButton(
            icon: 'icon_star',
            base: 'round_blue',
            semanticLabel: 'Levels',
            size: 60,
            onPressed: () => context.go('/levels'),
          ),
        ),
        const SizedBox(height: 14),
        _Captioned(
          caption: 'Settings',
          // A badge while a newer version waits; Settings has the Update row.
          child: ListenableBuilder(
            listenable: context.read<UpdateStatus>().changes,
            builder: (context, _) => RoundIconButton(
              icon: 'icon_settings',
              badge: context.read<UpdateStatus>().available ? '!' : null,
              semanticLabel: 'Settings',
              size: 60,
              onPressed: () => context.go('/settings'),
            ),
          ),
        ),
      ],
    );
  }
}

/// A small outlined name under a round button, so icons never have to be
/// guessed.
class _Captioned extends StatelessWidget {
  const _Captioned({required this.caption, required this.child});

  final String caption;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        child,
        const SizedBox(height: 2),
        ExcludeSemantics(
          child: Text(
            caption,
            style: GameTextStyles.badge.copyWith(fontSize: 13),
          ),
        ),
      ],
    );
  }
}
