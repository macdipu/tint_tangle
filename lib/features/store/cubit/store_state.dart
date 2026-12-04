import 'package:equatable/equatable.dart';
import 'package:tint_tangle/features/economy/economy_save.dart';
import 'package:tint_tangle/features/store/catalog/catalog.dart';

class StoreState extends Equatable {
  const StoreState({
    required this.tabs,
    required this.tab,
    required this.save,
    this.previewId,
  });

  /// Slots shown as tabs: cosmetic slots with items for sale, then Helpers.
  final List<CatalogSlot> tabs;
  final CatalogSlot tab;
  final EconomySave save;

  /// Item tried on in the preview; null shows the equipped look.
  final String? previewId;

  StoreState copyWith({
    CatalogSlot? tab,
    EconomySave? save,
    String? Function()? previewId,
  }) => StoreState(
    tabs: tabs,
    tab: tab ?? this.tab,
    save: save ?? this.save,
    previewId: previewId == null ? this.previewId : previewId(),
  );

  @override
  List<Object?> get props => [tabs, tab, save, previewId];
}
