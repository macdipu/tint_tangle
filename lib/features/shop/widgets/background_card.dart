import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/shop/cosmetics.dart';
import 'package:tint_tangle/features/shop/cubit/cosmetics_cubit.dart';
import 'package:tint_tangle/features/shop/widgets/buy_confirm_popup.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// One background on the shelf: a preview and its state (price, Equip or
/// Equipped). Tapping buys after a confirm, or equips an owned one.
class BackgroundCard extends StatelessWidget {
  const BackgroundCard({
    required this.item,
    required this.owned,
    required this.equipped,
    required this.coins,
    super.key,
  });

  final BackgroundItem item;
  final bool owned;
  final bool equipped;
  final int coins;

  bool get _canAfford => owned || coins >= item.price;

  static const _radius = BorderRadius.all(Radius.circular(16));
  static const _previewRadius = BorderRadius.vertical(top: Radius.circular(13));

  static const _frame = BoxDecoration(
    borderRadius: _radius,
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xE63D1C6B), Color(0xE61C0936)],
    ),
    border: Border.fromBorderSide(
      BorderSide(color: GameColors.brassLight, width: 3),
    ),
    boxShadow: [
      BoxShadow(color: GameColors.shadow, offset: Offset(1, 4), blurRadius: 6),
    ],
  );

  static const _equippedFrame = BoxDecoration(
    borderRadius: _radius,
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xE63D1C6B), Color(0xE61C0936)],
    ),
    border: Border.fromBorderSide(
      BorderSide(color: GameColors.success, width: 3),
    ),
    boxShadow: [
      BoxShadow(color: Color(0x8836D07A), blurRadius: 14, spreadRadius: 1),
    ],
  );

  // Luminance grey: an item the player cannot afford yet looks faded.
  static const _desaturate = ColorFilter.matrix(<double>[
    0.2, 0.6, 0.07, 0, 0, //
    0.2, 0.6, 0.07, 0, 0, //
    0.2, 0.6, 0.07, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);

  Future<void> _onPressed(BuildContext context) async {
    final cosmetics = context.read<CosmeticsCubit>();
    if (owned) {
      await cosmetics.equip(item);
      return;
    }
    if (!_canAfford) {
      _notEnough(context);
      return;
    }
    final yes = await showBuyConfirm(
      context,
      title: item.name,
      message: 'Hang this backdrop in your lab?',
      price: item.price,
      preview: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        child: Image.asset(item.asset, height: 160, fit: BoxFit.cover),
      ),
    );
    if (!yes) return;
    // The cubit spends through the economy, so coins never go negative even
    // if the balance changed while the popup was open.
    if (!await cosmetics.buy(item) && context.mounted) _notEnough(context);
  }

  void _notEnough(BuildContext context) {
    GameToast.show(
      context,
      message: 'Not enough coins',
      icon: GameToastIcon.coin,
    );
  }

  @override
  Widget build(BuildContext context) {
    final card = DecoratedBox(
      decoration: equipped ? _equippedFrame : _frame,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(3, 3, 3, 0),
              child: ClipRRect(borderRadius: _previewRadius, child: _preview()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
            child: Column(
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: GameTextStyles.body.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(height: 26, child: Center(child: _status())),
              ],
            ),
          ),
        ],
      ),
    );

    if (equipped) {
      return Semantics(
        container: true,
        label: '${item.name}, equipped',
        excludeSemantics: true,
        child: card,
      );
    }
    return GamePressable(
      semanticLabel: owned
          ? '${item.name}, equip'
          : '${item.name}, ${item.price} coins'
                '${_canAfford ? '' : ', not enough'}',
      pressedScale: 0.95,
      onPressed: () => _onPressed(context),
      child: card,
    );
  }

  Widget _preview() {
    final image = Image.asset(
      item.asset,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
    );
    if (_canAfford) return image;
    return ColorFiltered(colorFilter: _desaturate, child: image);
  }

  Widget _status() {
    if (equipped) {
      return const GameBadge(
        text: 'Equipped',
        color: GameColors.success,
        height: 24,
      );
    }
    if (owned) {
      return const GameBadge(text: 'Equip', color: GameColors.info, height: 24);
    }
    return PriceTag(amount: item.price, canAfford: _canAfford, size: 22);
  }
}
