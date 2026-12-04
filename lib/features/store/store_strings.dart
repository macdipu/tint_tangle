import 'package:tint_tangle/features/store/catalog/catalog.dart';

/// English names for catalog name keys and slot tabs. Moves to ARB with the
/// rest of the strings (M10); a test keeps every catalog key covered.
abstract final class StoreStrings {
  static const names = <String, String>{
    'store.bg.lab': 'Alchemy Lab',
    'store.bg.forest': 'Enchanted Forest',
    'store.bg.ocean': 'Deep Ocean',
    'store.bg.sunset': 'Sunset Cellar',
    'store.pass.calm_hour': 'Calm Hour',
  };

  static String name(CatalogItem item) => names[item.name] ?? item.name;

  static String tab(CatalogSlot slot) => switch (slot) {
    CatalogSlot.jar => 'Jars',
    CatalogSlot.background => 'Backgrounds',
    CatalogSlot.shelf => 'Shelves',
    CatalogSlot.liquid => 'Liquids',
    CatalogSlot.cork => 'Corks',
    CatalogSlot.pour => 'Pour',
    CatalogSlot.sound => 'Sounds',
    CatalogSlot.menuTheme => 'Menu',
    CatalogSlot.bundle => 'Bundles',
    CatalogSlot.pass => 'Helpers',
  };
}
