import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/data/repositories/daily_repository.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/economy/ledger_calm_store.dart';
import 'package:tint_tangle/features/shop/cosmetics.dart';
import 'package:tint_tangle/features/shop/cubit/cosmetics_cubit.dart';
import 'package:tint_tangle/features/shop/view/shop_page.dart';
import 'package:tint_tangle/features/shop/widgets/background_card.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/services/ads/interstitial_policy.dart';
import 'package:tint_tangle/services/analytics/analytics_service.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/services/haptics/haptics_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

void main() {
  late EconomyCubit economy;
  late CosmeticsCubit cosmetics;
  late DailyCubit daily;
  late FakeAdsService ads;
  late FakeAnalyticsService analytics;
  late InterstitialPolicy policy;

  final forest = Cosmetics.backgroundById('forest');
  final sunset = Cosmetics.backgroundById('sunset');

  Future<void> pump(
    WidgetTester tester, {
    int coins = 1000,
    bool adReady = true,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final ledger = Ledger(FakeEconomyRepository(coins));
    economy = EconomyCubit(ledger);
    cosmetics = CosmeticsCubit(ledger);
    daily = DailyCubit(FakeDailyRepository());
    ads = FakeAdsService(ready: adReady);
    analytics = FakeAnalyticsService();
    policy = InterstitialPolicy(store: LedgerCalmStore(ledger));
    addTearDown(economy.close);
    addTearDown(cosmetics.close);
    addTearDown(daily.close);
    await tester.runAsync(() async {
      await economy.load();
      await daily.load();
    });

    final sounds = RewardSounds(audio: NoopAudioService(), soundOn: () => true);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AdsService>.value(value: ads),
          RepositoryProvider<AnalyticsService>.value(value: analytics),
          RepositoryProvider<InterstitialPolicy>.value(value: policy),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: economy),
            BlocProvider.value(value: cosmetics),
            BlocProvider.value(value: daily),
          ],
          child: RewardSoundsScope(
            sounds: sounds,
            child: GameFeedbackScope(
              feedback: GameFeedback(
                audio: NoopAudioService(),
                haptics: FakeHapticsService(),
                soundOn: () => true,
                vibrationOn: () => true,
              ),
              child: MaterialApp(
                home: const ShopPage(),
                builder: (context, child) => GameToastHost(child: child!),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Lets toasts and count-ups finish so no timer outlives the test.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  }

  Future<void> tapCard(WidgetTester tester, String name) async {
    final card = find.text(name);
    await tester.scrollUntilVisible(
      card,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    // Bring the whole card in, not just the first pixels of its name.
    await tester.ensureVisible(
      find.ancestor(of: card, matching: find.byType(BackgroundCard)),
    );
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pumpAndSettle();
  }

  testWidgets('shows the store with coins, Calm Hour and backgrounds', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Store'), findsOneWidget);
    expect(find.byType(CoinCounter), findsOneWidget);
    expect(find.text('Calm Hour'), findsOneWidget);
    expect(find.text('+${DailyRules.bonusAdCoins}'), findsOneWidget);
    expect(find.byType(AdBadge), findsOneWidget);
    expect(find.byType(BackgroundCard), findsNWidgets(4));
    expect(find.text('Equipped'), findsOneWidget);
  });

  testWidgets('no bonus button when no ad is ready', (tester) async {
    await pump(tester, adReady: false);
    expect(find.text('+${DailyRules.bonusAdCoins}'), findsNothing);
  });

  testWidgets('buying asks first and spends only after Buy', (tester) async {
    await pump(tester);

    await tapCard(tester, forest.name);
    expect(find.text('Hang this backdrop in your lab?'), findsOneWidget);

    // Closing the popup buys nothing.
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(economy.state, 1000);
    expect(cosmetics.state.ownedBackgrounds, isNot(contains(forest.id)));

    await tapCard(tester, forest.name);
    await tester.tap(find.text('Buy'));
    await tester.pumpAndSettle();
    expect(economy.state, 1000 - forest.price);
    expect(cosmetics.state.ownedBackgrounds, contains(forest.id));
    expect(cosmetics.state.background, forest.id);
    await settle(tester);
  });

  testWidgets('an unaffordable item shows a toast and no popup', (
    tester,
  ) async {
    await pump(tester);

    await tapCard(tester, sunset.name);
    expect(find.text('Hang this backdrop in your lab?'), findsNothing);
    expect(find.text('Not enough coins'), findsOneWidget);
    expect(economy.state, 1000);
    await settle(tester);
  });

  testWidgets('an owned item equips on tap', (tester) async {
    await pump(tester);
    await tester.runAsync(() => cosmetics.buy(forest));
    await tester.pumpAndSettle();
    expect(cosmetics.state.background, forest.id);

    await tapCard(tester, 'Alchemy Lab');
    expect(cosmetics.state.background, Cosmetics.defaultBackgroundId);
    await settle(tester);
  });

  testWidgets('Calm Hour starts after the confirm', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buy'));
    await tester.pumpAndSettle();

    expect(policy.calmActive, isTrue);
    expect(economy.state, 1000 - CoinRules.calmHourPrice);
    expect(find.text('Calm Hour on'), findsOneWidget);
    await settle(tester);
  });

  testWidgets('Calm Hour without coins shows a toast', (tester) async {
    await pump(tester, coins: 10);

    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.text('Not enough coins'), findsOneWidget);
    expect(policy.calmActive, isFalse);
    expect(economy.state, 10);
    await settle(tester);
  });

  testWidgets('bonus ad pays coins once watched', (tester) async {
    await pump(tester);

    await tester.tap(find.text('+${DailyRules.bonusAdCoins}'));
    await settle(tester);

    expect(ads.shown, [AdPlacement.bonusCoins]);
    expect(analytics.names, [AnalyticsEvents.rewardedAd]);
    expect(economy.state, 1000 + DailyRules.bonusAdCoins);
    expect(
      find.text('${DailyRules.bonusAdsPerDay - 1} left today'),
      findsOneWidget,
    );
  });

  testWidgets('no coins when the ad is closed early', (tester) async {
    await pump(tester);
    ads.grantsReward = false;

    await tester.tap(find.text('+${DailyRules.bonusAdCoins}'));
    await settle(tester);

    expect(economy.state, 1000);
    expect(analytics.events, isEmpty);
  });
}
