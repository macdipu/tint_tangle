import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/data/repositories/potion_shop_repository.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/potion_shop/cubit/potion_shop_cubit.dart';
import 'package:tint_tangle/features/potion_shop/potion_shop_save.dart';
import 'package:tint_tangle/features/potion_shop/view/potion_shop_page.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/services/haptics/haptics_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

void main() {
  late Ledger ledger;
  late FakePotionShopRepository repo;

  const order = PotionOrder(
    customer: Customer.wizard,
    wants: {0: 1},
    coins: 30,
  );

  Future<void> pump(WidgetTester tester, PotionShopSave save) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    ledger = Ledger(FakeEconomyRepository(200));
    repo = FakePotionShopRepository(save);
    final economy = EconomyCubit(ledger);
    final shop = PotionShopCubit(repo, ledger, highestLevel: () => 12);
    addTearDown(economy.close);
    addTearDown(shop.close);
    await tester.runAsync(ledger.load);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: economy),
          BlocProvider.value(value: shop),
        ],
        child: RewardSoundsScope(
          sounds: RewardSounds(audio: NoopAudioService(), soundOn: () => true),
          child: GameFeedbackScope(
            feedback: GameFeedback(
              audio: NoopAudioService(),
              haptics: FakeHapticsService(),
              soundOn: () => true,
              vibrationOn: () => true,
            ),
            child: MaterialApp(
              home: const PotionShopPage(),
              builder: (context, child) => GameToastHost(child: child!),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  testWidgets('picking a familiar shows the pet', (tester) async {
    await pump(
      tester,
      PotionShopSave(
        orders: const [order],
        lastRestockMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    expect(find.text('Shelf'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Pick the Fox'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(find.text('Baby Fox'), findsOneWidget);
    expect(repo.saved.familiar.kind, FamiliarKind.fox);
  });

  testWidgets('serving an order pays coins', (tester) async {
    await pump(
      tester,
      PotionShopSave(
        potions: const {0: 1},
        orders: const [order, order, order],
        lastRestockMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    expect(find.text('Wizard wants'), findsNWidgets(3));
    await tester.ensureVisible(find.text('Serve').first);
    await tester.tap(find.text('Serve').first);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(ledger.coins, 200 + order.payout);
    expect(find.text('Wizard wants'), findsNWidgets(2));
    await settle(tester);
  });
}
