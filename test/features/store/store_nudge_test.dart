import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/features/economy/economy_save.dart';
import 'package:tint_tangle/features/store/catalog/catalog.dart';
import 'package:tint_tangle/features/store/store_nudge.dart';

import '../../helpers/test_catalog.dart';

void main() {
  final catalog = testCatalog();
  final cheapest =
      StoreNudge.affordable(
            catalog,
            const EconomySave(coins: 1 << 30),
            clearedLevel: 300,
          )
          .map((i) => Catalog.coinPrice(i) ?? 0)
          .where((p) => p > 0)
          .reduce((a, b) => a < b ? a : b);

  test('nothing affordable with no coins; passes never count', () {
    expect(
      StoreNudge.affordable(
        catalog,
        const EconomySave(coins: 0),
        clearedLevel: 300,
      ),
      isEmpty,
    );
    for (final i in StoreNudge.affordable(
      catalog,
      const EconomySave(coins: 1 << 30),
      clearedLevel: 300,
    )) {
      expect(i.slot, isNot(CatalogSlot.pass));
    }
  });

  test('a win that crosses a price reports that item, once', () {
    final after = EconomySave(coins: cheapest);
    final newly = StoreNudge.newlyAffordable(
      catalog,
      after,
      before: cheapest - 1,
      clearedLevel: 300,
    );
    expect(newly, isNotEmpty);
    expect(Catalog.coinPrice(newly.first), cheapest);
    expect(
      StoreNudge.newlyAffordable(
        catalog,
        after,
        before: cheapest,
        clearedLevel: 300,
      ),
      isEmpty,
    );
  });
}
