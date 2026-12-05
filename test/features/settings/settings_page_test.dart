import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/core/config/app_info.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';
import 'package:tint_tangle/data/repositories/tips_repository.dart';
import 'package:tint_tangle/features/reminders/reminder_ask.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/features/settings/view/settings_page.dart';
import 'package:tint_tangle/features/updates/update_status.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/services/haptics/haptics_service.dart';
import 'package:tint_tangle/services/links/link_service.dart';
import 'package:tint_tangle/services/notifications/reminder_service.dart';
import 'package:tint_tangle/services/updates/update_service.dart';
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

  Future<void> pump(
    WidgetTester tester, {
    AdsService? ads,
    AppInfo info = AppInfo.unknown,
    LinkService? links,
    ReminderService? reminders,
    TipsRepository? tips,
    UpdateStatus? updates,
  }) async {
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
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<AdsService>.value(value: ads ?? FakeAdsService()),
          RepositoryProvider<AppInfo>.value(value: info),
          RepositoryProvider<UpdateStatus>.value(
            value: updates ?? UpdateStatus(const NoUpdateService()),
          ),
          RepositoryProvider<LinkService>.value(
            value: links ?? FakeLinkService(),
          ),
          RepositoryProvider<ReminderService>.value(
            value: reminders ?? FakeReminderService(),
          ),
          RepositoryProvider<TipsRepository>.value(
            value: tips ?? FakeTipsRepository(),
          ),
        ],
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
    expect(find.byType(GameToggleRow), findsNWidgets(6));
    expect(find.text('Music'), findsOneWidget);
    expect(find.text('Colour-blind symbols'), findsOneWidget);
    expect(find.text('Sound'), findsOneWidget);
    expect(find.text('Vibration (haptics)'), findsOneWidget);
    expect(find.text('Reduce motion'), findsOneWidget);
    expect(find.text('Daily reminders'), findsOneWidget);
    expect(find.text('Tint Tangle'), findsOneWidget);
    expect(find.text('Coins have no real-world value.'), findsOneWidget);
    expect(find.text('Ad privacy choices'), findsNothing);
  });

  testWidgets('rows change the saved settings', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Sound'));
    await tester.pumpAndSettle();
    expect(settings.state.soundOn, isFalse);

    await tester.tap(find.text('Vibration (haptics)'));
    await tester.pumpAndSettle();
    expect(settings.state.vibrationOn, isFalse);

    await tester.tap(find.text('Reduce motion'));
    await tester.pumpAndSettle();
    expect(settings.state.reduceMotion, isTrue);

    await tester.tap(find.text('Sound'));
    await tester.pumpAndSettle();
    expect(settings.state.soundOn, isTrue);
  });

  testWidgets('reminders: on asks the system, off cancels', (tester) async {
    final reminders = FakeReminderService();
    final tips = FakeTipsRepository();
    await pump(tester, reminders: reminders, tips: tips);

    await tester.tap(find.text('Daily reminders'));
    await tester.pumpAndSettle();
    expect(reminders.permissionAsked, isTrue);
    expect(settings.state.remindersOn, isTrue);
    // Chosen in Settings, so the menu never asks.
    expect(tips.seen(ReminderAsk.tip), isTrue);

    await tester.tap(find.text('Daily reminders'));
    await tester.pumpAndSettle();
    expect(settings.state.remindersOn, isFalse);
  });

  testWidgets('reminders: a blocked permission keeps the switch off', (
    tester,
  ) async {
    await pump(tester, reminders: FakeReminderService(allowed: false));

    await tester.tap(find.text('Daily reminders'));
    await tester.pump();
    expect(settings.state.remindersOn, isFalse);
    expect(find.textContaining('Notifications are blocked'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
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

  testWidgets('no policy URL: no policy button, no version row', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Privacy policy'), findsNothing);
    expect(find.textContaining('Version'), findsNothing);
  });

  testWidgets('shows the version and opens the privacy policy', (tester) async {
    final links = FakeLinkService();
    await pump(
      tester,
      links: links,
      info: const AppInfo(
        version: '1.2.3',
        buildNumber: '45',
        privacyPolicyUrl: 'https://example.com/privacy',
      ),
    );

    expect(find.text('Version 1.2.3 (45)'), findsOneWidget);
    await tester.tap(find.text('Privacy policy'));
    await tester.pumpAndSettle();
    expect(links.opened, [Uri.parse('https://example.com/privacy')]);
  });

  testWidgets('a link that will not open says so', (tester) async {
    await pump(
      tester,
      links: FakeLinkService(succeeds: false),
      info: const AppInfo(
        version: '1.0.0',
        buildNumber: '1',
        privacyPolicyUrl: 'https://example.com/privacy',
      ),
    );

    await tester.tap(find.text('Privacy policy'));
    await tester.pump();
    expect(find.text('Could not open the browser.'), findsOneWidget);
    // Let the toast timer run out so the test ends clean.
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  });

  testWidgets('an update row appears while a new version waits', (
    tester,
  ) async {
    final service = FakeUpdateService();
    final updates = UpdateStatus(service);
    addTearDown(updates.dispose);
    await pump(tester, updates: updates);
    expect(find.text('A new version is available'), findsNothing);

    updates.update(const UpdateCheck(available: true, flexibleAllowed: true));
    await tester.pumpAndSettle();
    expect(find.text('A new version is available'), findsOneWidget);
    await tester.ensureVisible(find.text('Update'));
    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();
    expect(service.flexibleStarts, 1);
    expect(service.installs, 1);
  });
}
