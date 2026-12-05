import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/data/repositories/daily_repository.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/data/repositories/progress_repository.dart';
import 'package:tint_tangle/data/repositories/tips_repository.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/economy/ledger_calm_store.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/store/catalog/catalog.dart';
import 'package:tint_tangle/features/store/cubit/store_cubit.dart';
import 'package:tint_tangle/features/store/view/store_page.dart';
import 'package:tint_tangle/features/store/widgets/look_preview.dart';
import 'package:tint_tangle/features/store/widgets/store_item_card.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/services/ads/interstitial_policy.dart';
import 'package:tint_tangle/services/analytics/analytics_service.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/services/haptics/haptics_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

import '../../helpers/test_catalog.dart';

void main() {
  late Ledger ledger;
  late EconomyCubit economy;
  late DailyCubit daily;
  late ProgressCubit progress;
  late FakeAdsService ads;
  late FakeAnalyticsService analytics;
  late InterstitialPolicy policy;
  late FakeTipsRepository tips;

  const confirm = 'Add this to your lab? It is equipped right away.';

  Future<void> pump(
    WidgetTester tester, {
    int coins = 1000,
    bool adReady = true,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    ledger = Ledger(FakeEconomyRepository(coins));
    economy = EconomyCubit(ledger);
    daily = DailyCubit(FakeDailyRepository());
    progress = ProgressCubit(FakeProgressRepository());
    ads = FakeAdsService(ready: adReady);
    analytics = FakeAnalyticsService();
    policy = InterstitialPolicy(store: LedgerCalmStore(ledger));
    tips = FakeTipsRepository();
    addTearDown(economy.close);
    addTearDown(daily.close);
    addTearDown(progress.close);
    await tester.runAsync(() async {
      await economy.load();
      await daily.load();
      await progress.load();
    });

    final sounds = RewardSounds(audio: NoopAudioService(), soundOn: () => true);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AdsService>.value(value: ads),
          RepositoryProvider<AnalyticsService>.value(value: analytics),
          RepositoryProvider<InterstitialPolicy>.value(value: policy),
          RepositoryProvider<Catalog>.value(value: testCatalog()),
          RepositoryProvider<TipsRepository>.value(value: tips),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: economy),
            BlocProvider.value(value: daily),
            BlocProvider.value(value: progress),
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
                home: const StorePage(),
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
    final card = find.ancestor(
      of: find.text(name),
      matching: find.byType(StoreItemCard),
    );
    await tester.scrollUntilVisible(
      card,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pumpAndSettle();
  }

  /// Item tried on in the preview (the panel may be scrolled out of the
  /// lazy list, so read the cubit).
  String? previewId(WidgetTester tester) => tester
      .element(find.byType(StoreItemCard).first)
      .read<StoreCubit>()
      .state
      .previewId;

  Future<void> openTab(WidgetTester tester, String label) async {
    final tab = find.text(label);
    await tester.ensureVisible(tab);
    await tester.pumpAndSettle();
    await tester.tap(tab);
    await tester.pumpAndSettle();
  }

  Future<void> openHelpers(WidgetTester tester) => openTab(tester, 'Helpers');
  Future<void> openBackgrounds(WidgetTester tester) =>
      openTab(tester, 'Backgrounds');

  testWidgets('shows tabs from the catalog, preview and backgrounds', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Store'), findsOneWidget);
    expect(find.byType(CoinCounter), findsOneWidget);
    for (final tab in ['Jars', 'Backgrounds', 'Shelves', 'Corks', 'Pour']) {
      expect(find.text(tab), findsOneWidget, reason: tab);
    }
    expect(find.text('Your look'), findsOneWidget);
    expect(find.text('+${DailyRules.bonusAdCoins}'), findsOneWidget);
    // Jars open first; cards without an image are drawn bottles.
    expect(find.text('Apothecary Jar'), findsOneWidget);
    expect(find.byType(LookPreview), findsAtLeastNWidgets(3));

    await openBackgrounds(tester);
    // Background cards show their image, not a drawn bottle; only the
    // preview panel (if still built in the lazy list) is a LookPreview.
    expect(find.byType(LookPreview).evaluate().length, lessThanOrEqualTo(1));
    expect(find.byType(StoreItemCard), findsAtLeastNWidgets(4));
    expect(find.text('Equipped'), findsOneWidget);
    expect(find.text('Reset look'), findsNothing);
  });

  testWidgets('no bonus button when no ad is ready', (tester) async {
    await pump(tester, adReady: false);
    expect(find.text('+${DailyRules.bonusAdCoins}'), findsNothing);
  });

  testWidgets('buying asks first, then spends, owns and equips', (
    tester,
  ) async {
    await pump(tester);
    await openBackgrounds(tester);

    await tapCard(tester, 'Enchanted Forest');
    expect(find.text(confirm), findsOneWidget);
    expect(previewId(tester), 'bg.forest');

    // Closing the popup buys nothing.
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(economy.state, 1000);
    expect(ledger.save.owned, isNot(contains('bg.forest')));

    await tapCard(tester, 'Enchanted Forest');
    await tester.tap(find.text('Buy'));
    await tester.pumpAndSettle();
    expect(economy.state, 500);
    expect(ledger.save.owned, contains('bg.forest'));
    expect(ledger.save.equipped['background'], 'bg.forest');
    expect(previewId(tester), isNull);
    await settle(tester);
  });

  testWidgets('a bundle lists its items before buying, then wears them', (
    tester,
  ) async {
    await pump(tester, coins: 2000);
    await openTab(tester, 'Bundles');

    await tapCard(tester, "Alchemist's Kit");
    const includes =
        'Includes: Test Tube, Wooden Pedestal, Glass Stopper, Luminous.';
    expect(find.textContaining(includes), findsWidgets);
    expect(previewId(tester), 'bundle.alchemist');

    await tester.tap(find.text('Buy'));
    await tester.pumpAndSettle();
    expect(economy.state, 650);
    expect(ledger.save.equipped['jar'], 'jar.tube');
    expect(ledger.save.equipped['liquid'], 'liquid.luminous');
    expect(find.text('Equip'), findsOneWidget);
    await settle(tester);
  });

  testWidgets('an unaffordable item previews with a toast, no popup', (
    tester,
  ) async {
    await pump(tester);
    await openBackgrounds(tester);

    await tapCard(tester, 'Sunset Cellar');
    expect(find.text(confirm), findsNothing);
    expect(find.text('Not enough coins'), findsOneWidget);
    expect(previewId(tester), 'bg.sunset');
    expect(economy.state, 1000);
    await settle(tester);
  });

  testWidgets('an owned item equips on tap and reset goes back to default', (
    tester,
  ) async {
    await pump(tester);
    await tester.runAsync(
      () => ledger.buyItem('bg.forest', price: 500, equipSlot: 'background'),
    );
    await tester.pumpAndSettle();
    await openBackgrounds(tester);

    await tapCard(tester, 'Alchemy Lab');
    expect(ledger.save.equipped['background'], 'bg.lab');

    await tapCard(tester, 'Enchanted Forest');
    expect(ledger.save.equipped['background'], 'bg.forest');

    final reset = find.text('Reset look');
    await tester.scrollUntilVisible(
      reset,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(ledger.save.equipped, isEmpty);
    expect(ledger.save.owned, contains('bg.forest'));
    await settle(tester);
  });

  testWidgets('buying a jar equips it for the game', (tester) async {
    await pump(tester);
    await tapCard(tester, 'Apothecary Jar');
    await tester.tap(find.text('Buy'));
    await tester.pumpAndSettle();
    expect(economy.state, 200);
    expect(ledger.save.equipped['jar'], 'jar.apothecary');
    await settle(tester);
  });

  testWidgets('Calm Hour lives in Helpers and starts after the confirm', (
    tester,
  ) async {
    await pump(tester);
    await openHelpers(tester);
    expect(find.byType(StoreItemCard), findsNothing);

    await tester.ensureVisible(find.text('1 hour'));
    await tester.tap(find.text('1 hour'));
    await tester.pumpAndSettle();
    // The confirm popup sits on top of the helper rows' own Buy buttons.
    await tester.tap(find.text('Buy').last);
    await tester.pumpAndSettle();

    expect(policy.calmActive, isTrue);
    expect(economy.state, 1000 - CoinRules.calmHourPrice);
    expect(find.text('Ad breaks off'), findsOneWidget);
    await settle(tester);
  });

  testWidgets('Calm Day runs 24 hours; no second pass while it runs', (
    tester,
  ) async {
    await pump(tester, coins: 5000);
    await openHelpers(tester);
    await tester.ensureVisible(find.text('24 hours'));
    // The card sits at the bottom edge; pull it up into the middle.
    await tester.drag(find.text('24 hours'), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('24 hours'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(Ribbon, 'Calm Day'), findsOneWidget);
    await tester.tap(find.text('Buy').last);
    await tester.pumpAndSettle();

    expect(policy.calmMinutesLeft, 24 * 60);
    expect(economy.state, 5000 - CoinRules.calmDayPrice);
    expect(find.text('1 hour'), findsNothing);
    await settle(tester);
  });

  testWidgets('Helpers sells a hint into the inventory', (tester) async {
    await pump(tester);
    await openHelpers(tester);
    expect(find.text('Hint  x0'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Buy one Hint'));
    await tester.pumpAndSettle();

    expect(economy.ledger.itemCount(HelperItem.hint), 1);
    expect(economy.state, 1000 - HelperItem.hint.basePrice);
    expect(find.text('Hint  x1'), findsOneWidget);
    await settle(tester);
  });

  testWidgets('Calm Hour without coins shows a toast', (tester) async {
    await pump(tester, coins: 10);
    await openHelpers(tester);

    await tester.ensureVisible(find.text('1 hour'));
    await tester.tap(find.text('1 hour'));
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
