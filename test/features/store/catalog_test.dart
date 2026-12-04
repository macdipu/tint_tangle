import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/features/economy/economy_config.dart';
import 'package:tint_tangle/features/game/flame/look/look.dart';
import 'package:tint_tangle/features/store/catalog/catalog.dart';
import 'package:tint_tangle/features/store/catalog/catalog_validator.dart';
import 'package:tint_tangle/features/store/store_strings.dart';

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

    test('sells six backgrounds, lab free by default', () {
      final sold = catalog.forSale(CatalogSlot.background);
      expect(sold.map((i) => i.id), [
        'bg.lab',
        'bg.forest',
        'bg.ocean',
        'bg.sunset',
        'bg.library',
        'bg.cave',
      ]);
      expect(sold.map(Catalog.coinPrice), [null, 500, 1000, 1500, 1200, 1500]);
      expect(catalog.defaultFor(CatalogSlot.background)?.id, 'bg.lab');
    });

    test('every cosmetic id draws something in the game', () {
      const resolver = LookResolver();
      for (final item in catalog.items.where((i) => i.slot.isCosmetic)) {
        final look = resolver.resolve({item.slot.name: item.id});
        if (item.isDefault) {
          expect(look, Look.standard, reason: item.id);
        } else {
          expect(look, isNot(Look.standard), reason: item.id);
        }
      }
    });

    test('every name has an English string', () {
      for (final item in catalog.items) {
        expect(StoreStrings.names, contains(item.name), reason: item.id);
      }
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

    test('bundles hold paid cosmetics and really cost less', () {
      final jar = _item(
        'jar.a',
        CatalogSlot.jar,
        extra: {
          'price': {'amount': 500},
          'unlock': [
            {'type': 'coins'},
          ],
        },
      );
      Map<String, Object?> bundle(int amount, List<String> ids) => {
        'price': {'amount': amount},
        'unlock': [
          {'type': 'coins'},
        ],
        'contains': ids,
      };
      expect(
        check([
          jar,
          _item(
            'bundle.dear',
            CatalogSlot.bundle,
            extra: bundle(500, ['jar.a']),
          ),
        ]),
        contains('bundle.dear: bundle price 500 is not below 500'),
      );
      final calm = _item(
        'pass.p',
        CatalogSlot.pass,
        extra: {
          'grants': {'entitlement': 'no_interstitials', 'durationMinutes': 60},
        },
      );
      final mixed = check([
        lab,
        jar,
        calm,
        _item(
          'bundle.mix',
          CatalogSlot.bundle,
          extra: bundle(100, ['jar.a', 'pass.p', 'bg.lab']),
        ),
      ]);
      expect(
        mixed,
        contains('bundle.mix: bundle item pass.p is not a cosmetic'),
      );
      expect(
        mixed,
        contains('bundle.mix: bundle item bg.lab is free for everyone'),
      );
    });

    test('coins are the only currency', () {
      final gems = _item(
        'bg.g',
        CatalogSlot.background,
        extra: {
          'price': {'currency': 'gems', 'amount': 5},
        },
      );
      expect(check([lab, gems]), contains('bg.g: unknown currency gems'));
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
