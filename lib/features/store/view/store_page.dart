import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:tint_tangle/data/repositories/tips_repository.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/economy/economy_save.dart';
import 'package:tint_tangle/features/game/flame/look/look.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/store/catalog/catalog.dart';
import 'package:tint_tangle/features/store/cubit/store_cubit.dart';
import 'package:tint_tangle/features/store/item_state.dart';
import 'package:tint_tangle/features/store/store_nudge.dart';
import 'package:tint_tangle/features/store/store_strings.dart';
import 'package:tint_tangle/features/store/widgets/bonus_coins_button.dart';
import 'package:tint_tangle/features/store/widgets/buy_confirm_popup.dart';
import 'package:tint_tangle/features/store/widgets/calm_hour_card.dart';
import 'package:tint_tangle/features/store/widgets/helper_shop_card.dart';
import 'package:tint_tangle/features/store/widgets/look_preview.dart';
import 'package:tint_tangle/features/store/widgets/store_item_card.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Everything coins can buy, read from the catalog: one tab per slot that
/// has items, plus Helpers. Tapping an item tries it on in the preview at
/// the top; buying asks first, then debits, grants and equips in one write.
class StorePage extends StatelessWidget {
  const StorePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => StoreCubit(
      catalog: context.read<Catalog>(),
      ledger: context.read<EconomyCubit>().ledger,
    ),
    child: const _StoreView(),
  );
}

class _StoreView extends StatelessWidget {
  const _StoreView();

  /// Every look affordable now counts as seen, so the menu badge clears.
  void _markSeen(BuildContext context) {
    final tips = context.read<TipsRepository>();
    final cleared = context.read<ProgressCubit>().state.nextLevel - 1;
    for (final item in StoreNudge.affordable(
      context.read<Catalog>(),
      context.read<EconomyCubit>().ledger.save,
      clearedLevel: cleared,
    )) {
      final id = '${StoreNudge.seenPrefix}${item.id}';
      if (!tips.seen(id)) unawaited(tips.markSeen(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    _markSeen(context);
    final coins = context.select<EconomyCubit, int>((c) => c.state);
    final store = context.watch<StoreCubit>();
    final state = store.state;
    final cleared = context.select<ProgressCubit, int>(
      (c) => c.state.nextLevel - 1,
    );
    return GameScreen(
      title: 'Store',
      onBack: () => context.go('/'),
      trailing: [CoinCounter(value: coins)],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const Center(child: BonusCoinsButton()),
          const SizedBox(height: 12),
          _PreviewPanel(store: store),
          const SizedBox(height: 12),
          GameTabs(
            labels: [for (final t in state.tabs) StoreStrings.tab(t)],
            selectedIndex: state.tabs.indexOf(state.tab),
            onSelected: (i) => store.selectTab(state.tabs[i]),
          ),
          const SizedBox(height: 12),
          if (state.tab == CatalogSlot.pass)
            ..._helpers(store, coins)
          else ...[
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.66,
              children: [
                for (final item in store.items)
                  StoreItemCard(
                    item: item,
                    state: store.stateOf(item, clearedLevel: cleared),
                    previewing: state.previewId == item.id,
                    picture: item.assets.containsKey('image')
                        ? null
                        : _CardPicture(look: store.lookWith(item), item: item),
                    onPressed: () => _onItem(
                      context,
                      item,
                      store.stateOf(item, clearedLevel: cleared),
                    ),
                  ),
              ],
            ),
            if (state.save.equipped.isNotEmpty) ...[
              const SizedBox(height: 18),
              Center(
                child: GameButton(
                  label: 'Reset look',
                  variant: GameButtonVariant.secondary,
                  onPressed: store.resetLook,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  List<Widget> _helpers(StoreCubit store, int coins) => [
    HelperShopCard(coins: coins),
    const SizedBox(height: 12),
    for (final item in store.items)
      if (item.grants?.entitlement == EconomySave.noInterstitials)
        CalmHourCard(coins: coins),
  ];

  Future<void> _onItem(
    BuildContext context,
    CatalogItem item,
    ItemState state,
  ) async {
    final store = context.read<StoreCubit>();
    switch (state.status) {
      case ItemStatus.equipped:
        store.preview(item);
      case ItemStatus.owned:
        await store.equip(item);
      case ItemStatus.cantAfford:
        store.preview(item);
        _toast(context, 'Not enough coins');
      case ItemStatus.locked:
        store.preview(item);
        final level = state.level;
        _toast(
          context,
          level == null ? 'Not in the Store yet' : 'Clear level $level first',
        );
      case ItemStatus.buyable:
        store.preview(item);
        final yes = await showBuyConfirm(
          context,
          title: StoreStrings.name(item),
          message: item.slot == CatalogSlot.bundle
              ? '${_includes(store, item)}\nEverything is equipped right away.'
              : 'Add this to your lab? It is equipped right away.',
          price: state.price!,
          preview: LookPreview(look: store.lookWith(item), height: 160),
        );
        if (!yes) return;
        // Spent through the ledger, so coins never go negative even if the
        // balance changed while the popup was open.
        if (!await store.buy(item) && context.mounted) {
          _toast(context, 'Not enough coins');
        }
    }
  }

  void _toast(BuildContext context, String message) =>
      GameToast.show(context, message: message, icon: GameToastIcon.coin);
}

/// "Includes: A, B (owned), C." so a bundle shows what is inside before
/// anything is bought (design §11).
String _includes(StoreCubit store, CatalogItem bundle) {
  final owned = store.state.save.owned;
  final names = [
    for (final c in bundleContents(store.catalog, bundle))
      '${StoreStrings.name(c)}${owned.contains(c.id) ? ' (owned)' : ''}',
  ];
  return 'Includes: ${names.join(', ')}.';
}

/// A cosmetic without its own image (jar, shelf, liquid, cork, pour) is
/// shown as one bottle drawn with it, over a dark card.
class _CardPicture extends StatelessWidget {
  const _CardPicture({required this.look, required this.item});

  final Look look;
  final CatalogItem item;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0x55100420),
    child: LookPreview(
      look: look,
      height: double.infinity,
      single: true,
      pouring: item.slot == CatalogSlot.pour,
      showBackground: false,
    ),
  );
}

class _PreviewPanel extends StatelessWidget {
  const _PreviewPanel({required this.store});

  final StoreCubit store;

  @override
  Widget build(BuildContext context) {
    final id = store.state.previewId;
    final item = id == null ? null : store.catalog.byId(id);
    return GamePanel(
      title: item == null ? 'Your look' : 'Trying on',
      style: GamePanelStyle.wood,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LookPreview(look: store.previewLook),
          if (item != null) ...[
            const SizedBox(height: 8),
            Text(
              StoreStrings.name(item),
              textAlign: TextAlign.center,
              style: GameTextStyles.body.copyWith(fontWeight: FontWeight.w700),
            ),
            if (item.slot == CatalogSlot.bundle)
              Text(
                _includes(store, item),
                textAlign: TextAlign.center,
                style: GameTextStyles.body,
              ),
          ],
        ],
      ),
    );
  }
}
