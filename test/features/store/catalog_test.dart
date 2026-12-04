import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/features/economy/economy_config.dart';
import 'package:tint_tangle/features/shop/cosmetics.dart';
import 'package:tint_tangle/features/store/catalog/catalog.dart';
import 'package:tint_tangle/features/store/catalog/catalog_validator.dart';

Catalog _bundled() => Catalog.fromJson(
  jsonDecode(File(Catalog.asset).readAsStringSync()) as Map<String, Object?>,
);

CatalogItem _item(String id, CatalogSlot slot, {Map<String, Object?>? extra}) =>
    CatalogItem.fromJson({
      'id': id,
      'slot': slot.name,
      'name': 'store.$id',
      ...?extra,
    });

void main() {
  group('bundled catalog', () {
    final catalog = _bundled();

    test('passes every rule, and every asset file exists', () {
      expect(
        CatalogValidator.validate(
          catalog,
          assetExists: (p) => File(p).existsSync(),
        ),
        isEmpty,
      );
    });

    test('backgrounds match the shop until the store reads the catalog', () {
      // Old shop ids are the catalog ids without the "bg." prefix.
      final shop = {for (final b in Cosmetics.backgrounds) 'bg.${b.id}': b};
      final sold = catalog.forSale(CatalogSlot.background);
      expect(sold.map((i) => i.id), shop.keys);
      for (final item in sold) {
        expect(
          Catalog.coinPrice(item) ?? 0,
          shop[item.id]!.price,
          reason: item.id,
        );
        expect(item.assets['image'], shop[item.id]!.asset);
      }
      expect(catalog.defaultFor(CatalogSlot.background)?.id, 'bg.lab');
    });

    test('Calm Hour is priced from EconomyConfig', () {
      final calm = catalog.byId('pass.calm_hour')!;
      expect(Catalog.coinPrice(calm), const EconomyConfig().calmHourPrice);
      expect(
        Catalog.coinPrice(calm, EconomyConfig.fromJson({'calmHourPrice': 7})),
        7,
      );
      expect(calm.grants?.entitlement, 'no_interstitials');
    });
  });

  group('validator', () {
    List<String> check(List<CatalogItem> items) =>
        CatalogValidator.validate(Catalog(version: 1, items: items));

    final lab = _item(
      'bg.lab',
      CatalogSlot.background,
      extra: {
        'unlock': [
          {'type': 'default'},
        ],
      },
    );

    test('flags duplicate ids and wrong prefixes', () {
      expect(check([lab, lab]), contains('bg.lab: duplicate id'));
      expect(
        check([_item('jar.x', CatalogSlot.background)]).first,
        contains('must start with bg.'),
      );
    });

    test('a cosmetic slot needs exactly one free default', () {
      expect(
        check([_item('bg.a', CatalogSlot.background)]),
        contains('background: needs exactly one default, has 0'),
      );
      final paidDefault = _item(
        'bg.b',
        CatalogSlot.background,
        extra: {
          'unlock': [
            {'type': 'default'},
          ],
          'price': {'amount': 5},
        },
      );
      expect(
        check([paidDefault]),
        contains('bg.b: a default item must be free'),
      );
    });

    test('coin items need a price; passes last at most 24 h', () {
      final free = _item(
        'bg.c',
        CatalogSlot.background,
        extra: {
          'unlock': [
            {'type': 'coins'},
          ],
        },
      );
      expect(
        check([lab, free]),
        contains('bg.c: sold for coins but has no price > 0'),
      );
      final week = _item(
        'pass.week',
        CatalogSlot.pass,
        extra: {
          'grants': {
            'entitlement': 'no_interstitials',
            'durationMinutes': 10080,
          },
        },
      );
      expect(
        check([week]),
        contains('pass.week: grant must last 1 min to 24 h'),
      );
      expect(
        check([_item('pass.none', CatalogSlot.pass)]),
        contains('pass.none: a pass must grant an entitlement'),
      );
    });

    test('bundles must hold existing items', () {
      final bundle = _item(
        'bundle.x',
        CatalogSlot.bundle,
        extra: {
          'contains': ['bg.lab', 'jar.ghost'],
        },
      );
      expect(
        check([lab, bundle]),
        contains('bundle.x: bundle item jar.ghost does not exist'),
      );
    });

    test('unknown slots are rejected while parsing', () {
      expect(
        () =>
            CatalogItem.fromJson(const {'id': 'x', 'slot': 'hat', 'name': 'n'}),
        throwsFormatException,
      );
    });

    test('forSale hides retired items and sorts', () {
      final old = _item(
        'bg.old',
        CatalogSlot.background,
        extra: {'retired': true, 'sort': -1},
      );
      final b = _item('bg.b', CatalogSlot.background, extra: {'sort': 5});
      final catalog = Catalog(version: 1, items: [b, old, lab]);
      expect(catalog.forSale(CatalogSlot.background).map((i) => i.id), [
        'bg.lab',
        'bg.b',
      ]);
    });
  });
}
