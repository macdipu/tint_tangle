import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/game/flame/look/look.dart';
import 'package:tint_tangle/features/store/catalog/catalog.dart';
import 'package:tint_tangle/features/store/cubit/store_state.dart';
import 'package:tint_tangle/features/store/item_state.dart';

export 'store_state.dart';

/// The Store screen: which tab is open, what is being tried on, and buying
/// or equipping through the [Ledger] (one write each, ADR-0003 D7).
class StoreCubit extends Cubit<StoreState> {
  StoreCubit({
    required this.catalog,
    required Ledger ledger,
    this.resolver = const LookResolver(),
  }) : _ledger = ledger,
       super(_initial(catalog, ledger)) {
    _ledger.addListener(_sync);
  }

  final Catalog catalog;
  final LookResolver resolver;
  final Ledger _ledger;

  static StoreState _initial(Catalog catalog, Ledger ledger) {
    final tabs = tabsFor(catalog);
    return StoreState(tabs: tabs, tab: tabs.first, save: ledger.save);
  }

  /// Tabs come from the catalog (design §5): a slot gets a tab once it has
  /// something to sell. Helpers (passes) always come last.
  static List<CatalogSlot> tabsFor(Catalog catalog) => [
    for (final s in CatalogSlot.values)
      if (s != CatalogSlot.pass && catalog.forSale(s).isNotEmpty) s,
    CatalogSlot.pass,
  ];

  void _sync() {
    if (!isClosed) emit(state.copyWith(save: _ledger.save));
  }

  List<CatalogItem> get items => catalog.forSale(state.tab);

  ItemState stateOf(CatalogItem item, {required int clearedLevel}) => itemState(
    item,
    catalog: catalog,
    save: state.save,
    clearedLevel: clearedLevel,
  );

  void selectTab(CatalogSlot tab) =>
      emit(state.copyWith(tab: tab, previewId: () => null));

  /// Tries [item] on in the preview (cosmetics and bundles).
  void preview(CatalogItem item) {
    if (!_wearable(item)) return;
    emit(state.copyWith(previewId: () => item.id));
  }

  static bool _wearable(CatalogItem item) =>
      item.slot.isCosmetic || item.slot == CatalogSlot.bundle;

  /// Slot to item id that wearing [item] sets: the item itself, or every
  /// cosmetic a bundle holds.
  Map<String, String> _wear(CatalogItem item) {
    final worn = item.slot == CatalogSlot.bundle
        ? bundleContents(catalog, item)
        : [item];
    return {
      for (final c in worn)
        if (c.slot.isCosmetic) c.slot.name: c.id,
    };
  }

  /// The equipped look with the previewed item swapped in.
  Look get previewLook {
    final item = state.previewId == null
        ? null
        : catalog.byId(state.previewId!);
    return resolver.resolve({
      ...state.save.equipped,
      if (item != null) ..._wear(item),
    });
  }

  /// Equipped look with [item] in its slot (for the buy popup).
  Look lookWith(CatalogItem item) =>
      resolver.resolve({...state.save.equipped, ..._wear(item)});

  /// Buys [item] for its coin price and equips it, in one ledger write.
  /// False when it is not for sale or no longer affordable.
  Future<bool> buy(CatalogItem item) async {
    if (item.slot == CatalogSlot.bundle) return await _buyBundle(item);
    final price = Catalog.coinPrice(item);
    if (price == null || !item.slot.isCosmetic) return false;
    final ok = await _ledger.buyItem(
      item.id,
      price: price,
      equipSlot: item.slot.name,
    );
    if (ok && !isClosed) emit(state.copyWith(previewId: () => null));
    return ok;
  }

  /// A bundle grants the items not owned yet, at the partial price, and
  /// equips all of them, in one ledger write.
  Future<bool> _buyBundle(CatalogItem bundle) async {
    final save = state.save;
    final price = bundlePrice(catalog, save, bundle);
    if (price == null) return false;
    final missing = [
      for (final c in bundleContents(catalog, bundle))
        if (!c.isDefault && !save.owned.contains(c.id)) c.id,
    ];
    if (missing.isEmpty) return true;
    final ok = await _ledger.buyItems(
      missing,
      price: price,
      equip: _wear(bundle),
    );
    if (ok && !isClosed) emit(state.copyWith(previewId: () => null));
    return ok;
  }

  /// Equips an owned (or default) item, or every item of an owned bundle.
  /// Free and instant.
  Future<void> equip(CatalogItem item) async {
    final owned = state.save.owned;
    if (item.slot == CatalogSlot.bundle) {
      final contents = bundleContents(catalog, item);
      if (!contents.every((c) => c.isDefault || owned.contains(c.id))) return;
      emit(state.copyWith(previewId: () => null));
      for (final e in _wear(item).entries) {
        await _ledger.equip(e.key, e.value);
      }
      return;
    }
    if (!item.isDefault && !owned.contains(item.id)) return;
    emit(state.copyWith(previewId: () => null));
    await _ledger.equip(item.slot.name, item.id);
  }

  /// Back to the free default in every slot. Owned items stay owned.
  Future<void> resetLook() async {
    emit(state.copyWith(previewId: () => null));
    await _ledger.resetLook();
  }

  @override
  Future<void> close() {
    _ledger.removeListener(_sync);
    return super.close();
  }
}
