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
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/services/ads/interstitial_policy.dart';
import 'package:tint_tangle/services/analytics/analytics_service.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/services/haptics/haptics_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

void main() {
  late Ledger ledger;
  late FakePotionShopRepository repo;
  late FakeAdsService ads;

  const order = PotionOrder(
    customer: Customer.wizard,
    wants: {0: 1},
    coins: 30,
  );

  PotionShopSave stocked() => PotionShopSave(
    potions: const {0: 1},
    orders: const [order, order, order],
    lastRestockMs: DateTime.now().millisecondsSinceEpoch,
  );

  Future<void> pump(
    WidgetTester tester,
    PotionShopSave save, {
    bool adReady = true,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    ads = FakeAdsService(ready: adReady);
    ledger = Ledger(FakeEconomyRepository(200));
    repo = FakePotionShopRepository(save);
    final economy = EconomyCubit(ledger);
    final shop = PotionShopCubit(repo, ledger, highestLevel: () => 12);
    addTearDown(economy.close);
    addTearDown(shop.close);
    await tester.runAsync(ledger.load);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AdsService>.value(value: ads),
          RepositoryProvider.value(value: InterstitialPolicy()),
          RepositoryProvider<AnalyticsService>.value(
            value: FakeAnalyticsService(),
          ),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: economy),
            BlocProvider.value(value: shop),
          ],
          child: RewardSoundsScope(
            sounds: RewardSounds(
              audio: NoopAudioService(),
              soundOn: () => true,
            ),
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
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }

  Future<void> idle(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }

  Future<void> serveFirst(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Serve').first);
    await tester.tap(find.text('Serve').first);
    await idle(tester);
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
    await idle(tester);
    expect(find.text('Baby Fox'), findsOneWidget);
    expect(repo.saved.familiar.kind, FamiliarKind.fox);
  });

  testWidgets('serving an order pays coins', (tester) async {
    await pump(tester, stocked());
    expect(find.text('Wizard wants'), findsNWidgets(3));
    await serveFirst(tester);
    expect(ledger.coins, 200 + order.payout);
    expect(find.text('Order served!'), findsOneWidget);
    await tester.tap(find.text('Collect'));
    await tester.pumpAndSettle();
    expect(find.text('Order served!'), findsNothing);
    expect(find.text('Wizard wants'), findsNWidgets(2));
  });

  testWidgets('a watched ad doubles the order coins', (tester) async {
    await pump(tester, stocked());
    await serveFirst(tester);
    await tester.tap(find.text('Double it'));
    await idle(tester);
    expect(ads.shown, [AdPlacement.doubleOrder]);
    expect(ledger.coins, 200 + order.payout * 2);
    expect(find.text('Order served!'), findsNothing);
  });

  testWidgets('a skipped ad pays nothing extra', (tester) async {
    await pump(tester, stocked());
    ads.grantsReward = false;
    await serveFirst(tester);
    await tester.tap(find.text('Double it'));
    await idle(tester);
    expect(ledger.coins, 200 + order.payout);
    expect(find.text('Order served!'), findsOneWidget);
  });

  testWidgets('no ad offer when none is loaded', (tester) async {
    await pump(tester, stocked(), adReady: false);
    await serveFirst(tester);
    expect(find.text('Double it'), findsNothing);
    expect(find.text('Collect'), findsOneWidget);
  });
}
