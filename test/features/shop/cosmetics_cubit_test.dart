import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/shop/cosmetics.dart';
import 'package:tint_tangle/features/shop/cubit/cosmetics_cubit.dart';

void main() {
  late FakeEconomyRepository repo;
  late Ledger ledger;
  late EconomyCubit economy;
  late CosmeticsCubit cubit;

  final forest = Cosmetics.backgroundById('forest');

  setUp(() async {
    repo = FakeEconomyRepository(600);
    ledger = Ledger(repo);
    await ledger.load();
    economy = EconomyCubit(ledger);
    cubit = CosmeticsCubit(ledger);
  });

  tearDown(() async {
    await cubit.close();
    await economy.close();
  });

  test('starts with the lab background owned and equipped', () {
    expect(cubit.state.background, 'lab');
    expect(cubit.state.ownedBackgrounds, {'lab'});
  });

  test('buying spends coins, unlocks and equips in one save', () async {
    final before = repo.saves;
    expect(await cubit.buy(forest), isTrue);
    expect(economy.state, 100);
    expect(cubit.state.background, 'forest');
    expect(repo.saved.owned, {'bg.forest'});
    expect(repo.saved.equipped['background'], 'bg.forest');
    expect(repo.saves, before + 1);
  });

  test('cannot buy without enough coins', () async {
    expect(await cubit.buy(Cosmetics.backgroundById('ocean')), isFalse);
    expect(economy.state, 600);
    expect(cubit.state.ownedBackgrounds, {'lab'});
  });

  test('owned items can be re-equipped for free, unowned cannot', () async {
    await cubit.buy(forest);
    await cubit.equip(Cosmetics.backgroundById('lab'));
    expect(cubit.state.background, 'lab');
    await cubit.equip(Cosmetics.backgroundById('sunset'));
    expect(cubit.state.background, 'lab');
    expect(await cubit.buy(forest), isTrue);
    expect(economy.state, 100);
  });

  test('every catalog background has a generated asset', () {
    for (final b in Cosmetics.backgrounds) {
      expect(b.asset, 'assets/images/backgrounds/bg_${b.id}.png');
    }
  });
}
