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

  /// Tries [item] on in the preview (cosmetics only).
  void preview(CatalogItem item) {
    if (!item.slot.isCosmetic) return;
    emit(state.copyWith(previewId: () => item.id));
  }

  /// The equipped look with the previewed item swapped in.
  Look get previewLook {
    final item = state.previewId == null
        ? null
        : catalog.byId(state.previewId!);
    return resolver.resolve({
      ...state.save.equipped,
      if (item != null) item.slot.name: item.id,
    });
  }

  /// Equipped look with [item] in its slot (for the buy popup).
  Look lookWith(CatalogItem item) =>
      resolver.resolve({...state.save.equipped, item.slot.name: item.id});

  /// Buys [item] for its coin price and equips it, in one ledger write.
  /// False when it is not for sale or no longer affordable.
  Future<bool> buy(CatalogItem item) async {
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

  /// Equips an owned (or default) item. Free and instant.
  Future<void> equip(CatalogItem item) async {
    if (!item.isDefault && !state.save.owned.contains(item.id)) return;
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
