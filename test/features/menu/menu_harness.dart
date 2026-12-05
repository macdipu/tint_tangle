import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/data/repositories/daily_repository.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/data/repositories/engagement_repository.dart';
import 'package:tint_tangle/data/repositories/progress_repository.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';
import 'package:tint_tangle/data/repositories/tips_repository.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/engagement/cubit/engagement_cubit.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/menu/view/menu_page.dart';
import 'package:tint_tangle/features/menu/widgets/menu_daily_cards.dart';
import 'package:tint_tangle/features/reminders/reminder_ask.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/features/store/catalog/catalog.dart';
import 'package:tint_tangle/features/store/cubit/look_cubit.dart';
import 'package:tint_tangle/features/updates/update_status.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/services/haptics/haptics_service.dart';
import 'package:tint_tangle/services/notifications/reminder_service.dart';
import 'package:tint_tangle/services/updates/update_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

import '../../helpers/test_catalog.dart';

/// The menu with fake repositories, a settable clock and stub screens for
/// every route it can open (each stub shows "route" and the path).
///
/// The one-time daily tip and the reminder question count as seen unless
/// `freshTips`, so tests that do not look at them get no toast or popup.
class MenuHarness {
  MenuHarness({DateTime? now, this.coins = 100, bool freshTips = false})
    : now = now ?? DateTime(2026, 12, 4, 18, 30) {
    if (!freshTips) {
      tips.seenIds.addAll([MenuDailyCards.unlockTip, ReminderAsk.tip]);
    }
  }

  DateTime now;
  final int coins;

  final progressRepo = FakeProgressRepository();
  final dailyRepo = FakeDailyRepository();
  late final economyRepo = FakeEconomyRepository(coins);
  final audio = NoopAudioService();
  final haptics = FakeHapticsService();
  final tips = FakeTipsRepository();
  final Catalog catalog = testCatalog();
  final UpdateStatus updates = UpdateStatus(const NoUpdateService());
  final reminders = FakeReminderService();

  late final progress = ProgressCubit(progressRepo);
  late final ledger = Ledger(economyRepo);
  late final economy = EconomyCubit(ledger);
  late final daily = DailyCubit(dailyRepo, clock: () => now);
  late final look = LookCubit(ledger);
  late final settings = SettingsCubit(FakeSettingsRepository());
  late final engagement = EngagementCubit(
    FakeEngagementRepository(),
    ledger,
    cleared: () => progress.state.nextLevel - 1,
    clock: () => now,
  );

  /// Marks levels 1..[count] as cleared with [stars] each.
  void clearLevels(int count, {int stars = 3}) {
    for (var i = 1; i <= count; i++) {
      progressRepo.stars[i] = stars;
    }
  }

  /// The reward calendar already popped up today, so it stays shut.
  void calendarShownToday() {
    dailyRepo.saved = dailyRepo.saved.copyWith(
      lastPopupKey: now.year * 10000 + now.month * 100 + now.day,
    );
  }

  late final GoRouter router = _router();

  Widget _stub(String path) => Text('route $path');

  GoRouter _router() => GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => MenuPage(clock: () => now),
        routes: [
          for (final p in [
            'shop',
            'levels',
            'settings',
            'daily',
            'kit',
            'profile',
          ])
            GoRoute(path: p, builder: (context, state) => _stub('/$p')),
          GoRoute(
            path: 'play/:level',
            builder: (context, state) =>
                _stub('/play/${state.pathParameters['level']}'),
          ),
        ],
      ),
    ],
  );

  Future<void> pump(WidgetTester tester, {bool reduceMotion = false}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    await progress.load();
    await economy.load();
    await daily.load();

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<TipsRepository>.value(value: tips),
          RepositoryProvider<Catalog>.value(value: catalog),
          RepositoryProvider<UpdateStatus>.value(value: updates),
          RepositoryProvider<ReminderService>.value(value: reminders),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: progress),
            BlocProvider.value(value: economy),
            BlocProvider.value(value: daily),
            BlocProvider.value(value: look),
            BlocProvider.value(value: settings),
            BlocProvider.value(value: engagement),
          ],
          child: GameFeedbackScope(
            feedback: GameFeedback(
              audio: audio,
              haptics: haptics,
              soundOn: () => true,
              vibrationOn: () => true,
            ),
            child: RewardSoundsScope(
              sounds: RewardSounds(audio: audio, soundOn: () => true),
              child: MaterialApp.router(
                routerConfig: router,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(disableAnimations: reduceMotion),
                  child: GameToastHost(child: child!),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }
}
