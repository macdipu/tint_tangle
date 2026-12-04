import 'package:tint_tangle/features/store/catalog/catalog.dart';

/// English names for catalog name keys and slot tabs. Moves to ARB with the
/// rest of the strings (M10); a test keeps every catalog key covered.
abstract final class StoreStrings {
  static const names = <String, String>{
    'store.bg.lab': 'Alchemy Lab',
    'store.bg.forest': 'Enchanted Forest',
    'store.bg.ocean': 'Deep Ocean',
    'store.bg.sunset': 'Sunset Cellar',
    'store.bg.library': 'Moonlit Library',
    'store.bg.cave': 'Crystal Cave',
    'store.jar.flask': 'Classic Flask',
    'store.jar.apothecary': 'Apothecary Jar',
    'store.jar.round': 'Round Flask',
    'store.jar.tube': 'Test Tube',
    'store.jar.fizz': 'Fizz Bottle',
    'store.shelf.pedestal': 'Brass Pedestal',
    'store.shelf.stone': 'Stone Pedestal',
    'store.shelf.wood': 'Wooden Pedestal',
    'store.shelf.jade': 'Jade Pedestal',
    'store.liquid.glossy': 'Glossy',
    'store.liquid.velvet': 'Velvet',
    'store.liquid.luminous': 'Luminous',
    'store.cork.wood': 'Wooden Cork',
    'store.cork.wax': 'Wax Seal',
    'store.cork.glass': 'Glass Stopper',
    'store.cork.gold': 'Gold Cap',
    'store.cork.crown': 'Crown Cap',
    'store.cork.crown_red': 'Red Crown Cap',
    'store.pour.stream': 'Classic Stream',
    'store.pour.silk': 'Silk Ribbon',
    'store.pour.sparkle': 'Sparkle Pour',
    'store.bundle.alchemist': "Alchemist's Kit",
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
