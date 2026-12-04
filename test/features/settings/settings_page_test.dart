import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/features/settings/view/settings_page.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/services/haptics/haptics_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Ads that say the law requires the privacy choices (EEA consent).
class _PrivacyAds extends FakeAdsService {
  int privacyShown = 0;

  @override
  Future<bool> privacyOptionsRequired() async => true;

  @override
  Future<void> showPrivacyOptions() async => privacyShown++;
}

void main() {
  late SettingsCubit settings;

  setUp(() => settings = SettingsCubit(FakeSettingsRepository()));
  tearDown(() => settings.close());

  Future<void> pump(WidgetTester tester, {AdsService? ads}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/settings',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Text('menu')),
        GoRoute(path: '/settings', builder: (_, _) => const SettingsPage()),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      RepositoryProvider<AdsService>.value(
        value: ads ?? FakeAdsService(),
        child: BlocProvider.value(
          value: settings,
          child: GameFeedbackScope(
            feedback: GameFeedback(
              audio: NoopAudioService(),
              haptics: FakeHapticsService(),
              soundOn: () => true,
              vibrationOn: () => true,
            ),
            child: MaterialApp.router(
              routerConfig: router,
              builder: (context, child) => GameToastHost(child: child!),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the toggles and the footer, no privacy button', (
    tester,
  ) async {
    await pump(tester);

    expect(find.byType(GameScreen), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.byType(GameToggleRow), findsNWidgets(5));
    expect(find.text('Music'), findsOneWidget);
    expect(find.text('Colour-blind symbols'), findsOneWidget);
    expect(find.text('Sound'), findsOneWidget);
    expect(find.text('Vibration'), findsOneWidget);
    expect(find.text('Reduce motion'), findsOneWidget);
    expect(find.text('Tint Tangle'), findsOneWidget);
    expect(find.text('Coins have no real-world value.'), findsOneWidget);
    expect(find.text('Ad privacy choices'), findsNothing);
  });

  testWidgets('rows change the saved settings', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Sound'));
    await tester.pumpAndSettle();
    expect(settings.state.soundOn, isFalse);

    await tester.tap(find.text('Vibration'));
    await tester.pumpAndSettle();
    expect(settings.state.vibrationOn, isFalse);

    await tester.tap(find.text('Reduce motion'));
    await tester.pumpAndSettle();
    expect(settings.state.reduceMotion, isTrue);

    await tester.tap(find.text('Sound'));
    await tester.pumpAndSettle();
    expect(settings.state.soundOn, isTrue);
  });

  testWidgets('privacy button appears when required and opens the form', (
    tester,
  ) async {
    final ads = _PrivacyAds();
    await pump(tester, ads: ads);

    expect(find.text('Ad privacy choices'), findsOneWidget);
    await tester.tap(find.text('Ad privacy choices'));
    await tester.pumpAndSettle();
    expect(ads.privacyShown, 1);
  });

  testWidgets('back goes to the menu', (tester) async {
    await pump(tester);

    await tester.tap(find.byType(GameBackButton));
    await tester.pumpAndSettle();
    expect(find.text('menu'), findsOneWidget);
  });
}
