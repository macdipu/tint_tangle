import 'package:flutter/widgets.dart';
import 'package:tint_tangle/features/store/catalog/catalog.dart';
import 'package:tint_tangle/features/store/item_state.dart';
import 'package:tint_tangle/features/store/store_strings.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// One item on a Store shelf: its picture, name and state (Equipped, Equip,
/// price or lock). The page decides what a tap does.
class StoreItemCard extends StatelessWidget {
  const StoreItemCard({
    required this.item,
    required this.state,
    required this.onPressed,
    this.previewing = false,
    this.picture,
    super.key,
  });

  final CatalogItem item;
  final ItemState state;
  final VoidCallback onPressed;

  /// Shown in the preview right now.
  final bool previewing;

  /// Drawn picture of the item; defaults to its catalog image.
  final Widget? picture;

  static const _radius = BorderRadius.all(Radius.circular(16));
  static const _previewRadius = BorderRadius.vertical(top: Radius.circular(13));
  static const _fill = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xE63D1C6B), Color(0xE61C0936)],
  );

  static const _frame = BoxDecoration(
    borderRadius: _radius,
    gradient: _fill,
    border: Border.fromBorderSide(
      BorderSide(color: GameColors.brassLight, width: 3),
    ),
    boxShadow: [
      BoxShadow(color: GameColors.shadow, offset: Offset(1, 4), blurRadius: 6),
    ],
  );

  static const _equippedFrame = BoxDecoration(
    borderRadius: _radius,
    gradient: _fill,
    border: Border.fromBorderSide(
      BorderSide(color: GameColors.success, width: 3),
    ),
    boxShadow: [
      BoxShadow(color: Color(0x8836D07A), blurRadius: 14, spreadRadius: 1),
    ],
  );

  static const _previewFrame = BoxDecoration(
    borderRadius: _radius,
    gradient: _fill,
    border: Border.fromBorderSide(BorderSide(color: GameColors.info, width: 3)),
    boxShadow: [
      BoxShadow(color: Color(0x884FC3F7), blurRadius: 14, spreadRadius: 1),
    ],
  );

  // Luminance grey: an item the player cannot afford yet looks faded.
  static const _desaturate = ColorFilter.matrix(<double>[
    0.2, 0.6, 0.07, 0, 0, //
    0.2, 0.6, 0.07, 0, 0, //
    0.2, 0.6, 0.07, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);

  String get _name => StoreStrings.name(item);

  String? get _lockReason {
    if (state.level != null) return 'Clear level ${state.level}';
    return switch (state.source) {
      'chest' => 'From chests',
      'achievement' => 'Achievement',
      'streak' => 'Win streak',
      'bundle' => 'In a bundle',
      _ => null,
    };
  }

  String get _semantics => switch (state.status) {
    ItemStatus.equipped => '$_name, equipped',
    ItemStatus.owned => '$_name, equip',
    ItemStatus.buyable => '$_name, ${state.price} coins',
    ItemStatus.cantAfford => '$_name, ${state.price} coins, not enough',
    ItemStatus.locked =>
      '$_name, locked${_lockReason == null ? '' : ', '
                '$_lockReason'}',
  };

  @override
  Widget build(BuildContext context) {
    final decoration = state.status == ItemStatus.equipped
        ? _equippedFrame
        : previewing
        ? _previewFrame
        : _frame;
    final card = DecoratedBox(
      decoration: decoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(3, 3, 3, 0),
              child: ClipRRect(borderRadius: _previewRadius, child: _picture()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
            child: Column(
              children: [
                Text(
                  _name,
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
    return GamePressable(
      semanticLabel: _semantics,
      pressedScale: 0.95,
      onPressed: onPressed,
      child: card,
    );
  }

  Widget _picture() {
    final asset = item.assets['icon'] ?? item.assets['image'];
    final image =
        picture ??
        (asset == null
            ? const SizedBox.expand()
            : Image.asset(
                asset,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ));
    return switch (state.status) {
      ItemStatus.cantAfford => ColorFiltered(
        colorFilter: _desaturate,
        child: image,
      ),
      ItemStatus.locked => LockOverlay(
        reason: _lockReason,
        borderRadius: BorderRadius.zero,
        child: image,
      ),
      _ => image,
    };
  }

  Widget _status() => switch (state.status) {
    ItemStatus.equipped => const GameBadge(
      text: 'Equipped',
      color: GameColors.success,
      height: 24,
    ),
    ItemStatus.owned => const GameBadge(
      text: 'Equip',
      color: GameColors.info,
      height: 24,
    ),
    ItemStatus.buyable || ItemStatus.cantAfford => PriceTag(
      amount: state.price ?? 0,
      canAfford: state.status == ItemStatus.buyable,
      size: 22,
    ),
    ItemStatus.locked => const GameBadge(
      text: 'Locked',
      color: GameColors.primary,
      height: 24,
    ),
  };
}
