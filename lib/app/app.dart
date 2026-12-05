import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/app/router/app_router.dart';
import 'package:tint_tangle/app/screen_view_logger.dart';
import 'package:tint_tangle/core/config/app_info.dart';
import 'package:tint_tangle/data/repositories/attempt_repository.dart';
import 'package:tint_tangle/data/repositories/daily_repository.dart';
import 'package:tint_tangle/data/repositories/engagement_repository.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/data/repositories/potion_shop_repository.dart';
import 'package:tint_tangle/data/repositories/progress_repository.dart';
import 'package:tint_tangle/data/repositories/review_repository.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';
import 'package:tint_tangle/data/repositories/tips_repository.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/engagement/achievement.dart';
import 'package:tint_tangle/features/engagement/cubit/engagement_cubit.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/menu/widgets/menu_streak.dart';
import 'package:tint_tangle/features/potion_shop/cubit/potion_shop_cubit.dart';
import 'package:tint_tangle/features/reminders/reminder_host.dart';
import 'package:tint_tangle/features/review/review_prompter.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/features/store/catalog/catalog.dart';
import 'package:tint_tangle/features/store/cubit/look_cubit.dart';
import 'package:tint_tangle/features/updates/update_host.dart';
import 'package:tint_tangle/features/updates/update_status.dart';
import 'package:tint_tangle/l10n/l10n.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/services/ads/interstitial_policy.dart';
import 'package:tint_tangle/services/analytics/analytics_service.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/services/audio/music_host.dart';
import 'package:tint_tangle/services/audio/music_service.dart';
import 'package:tint_tangle/services/haptics/haptics_service.dart';
import 'package:tint_tangle/services/links/link_service.dart';
import 'package:tint_tangle/services/notifications/reminder_service.dart';
import 'package:tint_tangle/services/review/review_service.dart';
import 'package:tint_tangle/services/updates/update_service.dart';
import 'package:tint_tangle/ui_kit/feedback/game_feedback.dart';
import 'package:tint_tangle/ui_kit/feedback/game_feedback_scope.dart';
import 'package:tint_tangle/ui_kit/motion/game_motion.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_sounds.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_sounds_scope.dart';
import 'package:tint_tangle/ui_kit/screen/game_ui_scale.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_toast_host.dart';
import 'package:tint_tangle/ui_kit/theme/game_theme.dart';

class TintTangleApp extends StatelessWidget {
  const TintTangleApp({
    required this.levels,
    required this.progress,
    required this.ledger,
    required this.catalog,
    required this.daily,
    required this.ads,
    required this.interstitials,
    required this.analytics,
    required this.settings,
    required this.tips,
    required this.attempts,
    this.appInfo = AppInfo.unknown,
    this.links = const UrlLauncherLinkService(),
    this.music,
    this.reminders = const NoReminderService(),
    this.updates = const NoUpdateService(),
    this.review,
    this.potionShop,
    this.engagement,
    super.key,
  });

  final LevelRepository levels;
  final ProgressRepository progress;

  /// Coins, items and passes; loaded before the app starts.
  final Ledger ledger;

  /// Everything the Store sells (assets/catalog/catalog.json).
  final Catalog catalog;
  final DailyRepository daily;
  final AdsService ads;
  final InterstitialPolicy interstitials;
  final AnalyticsService analytics;
  final SettingsRepository settings;
  final TipsRepository tips;
  final AttemptRepository attempts;
  final AppInfo appInfo;
  final LinkService links;

  /// Null plays the generated loop through flame_audio.
  final MusicService? music;

  /// Opt-in daily reminders (local notifications).
  final ReminderService reminders;

  /// Play in-app updates.
  final UpdateService updates;

  /// Play review card after a good win; null asks nobody.
  final ReviewPrompter? review;

  /// Potion Shop save; null keeps it in memory (tests).
  final PotionShopRepository? potionShop;

  /// Missions, streak and chests save; null keeps it in memory (tests).
  final EngagementRepository? engagement;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<LevelRepository>.value(value: levels),
        RepositoryProvider<AdsService>.value(value: ads),
        RepositoryProvider<InterstitialPolicy>.value(value: interstitials),
        RepositoryProvider<AnalyticsService>.value(value: analytics),
        RepositoryProvider<TipsRepository>.value(value: tips),
        RepositoryProvider<AttemptRepository>.value(value: attempts),
        RepositoryProvider<AppInfo>.value(value: appInfo),
        RepositoryProvider<Catalog>.value(value: catalog),
        RepositoryProvider<LinkService>.value(value: links),
        RepositoryProvider<ReminderService>.value(value: reminders),
        RepositoryProvider<UpdateService>.value(value: updates),
        RepositoryProvider<UpdateStatus>(
          create: (_) => UpdateStatus(updates),
          dispose: (s) => s.dispose(),
        ),
        RepositoryProvider<ReviewPrompter>.value(
          value:
              review ??
              ReviewPrompter(const NoReviewService(), MemoryReviewRepository()),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => SettingsCubit(settings)),
          BlocProvider(
            create: (_) {
              final cubit = ProgressCubit(progress);
              unawaited(cubit.load());
              return cubit;
            },
          ),
          BlocProvider(
            create: (_) {
              final cubit = DailyCubit(daily, ledger: ledger);
              unawaited(cubit.load());
              return cubit;
            },
          ),
          BlocProvider(create: (_) => EconomyCubit(ledger)),
          BlocProvider(create: (_) => LookCubit(ledger)),
          BlocProvider(
            create: (context) => EngagementCubit(
              engagement ?? FakeEngagementRepository(),
              ledger,
              cleared: () => context.read<ProgressCubit>().state.nextLevel - 1,
              stats: () {
                final progress = context.read<ProgressCubit>().state;
                return AchievementStats(
                  cleared: progress.nextLevel - 1,
                  stars: progress.totalStars,
                  challengeStreak: MenuStreak.days(
                    context.read<DailyCubit>().state,
                    freezes: ledger.itemCount(HelperItem.streakFreeze),
                  ),
                );
              },
            ),
          ),
          BlocProvider(
            create: (context) => PotionShopCubit(
              potionShop ?? FakePotionShopRepository(),
              ledger,
              highestLevel: () =>
                  context.read<ProgressCubit>().state.nextLevel - 1,
              onServed: () => context.read<EngagementCubit>().orderServed(),
            ),
          ),
        ],
        child: MaterialApp.router(
          title: 'Tint Tangle',
          debugShowCheckedModeBanner: false,
          theme: GameTheme.build(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: appRouter,
          // The toast host sits above every page, so GameToast.show works
          // from anywhere.
          // GameUiScale outermost: tablets get the phone layout, enlarged.
          builder: (context, child) => GameUiScale(
            child: BlocSelector<SettingsCubit, SettingsState, bool>(
              selector: (s) => s.reduceMotion,
              builder: (context, reduce) => GameMotionScope(
                reduceMotion: reduce,
                child: _KitScopes(
                  child: GameToastHost(
                    child: MusicHost(
                      service: music,
                      child: _DailyRefresh(
                        child: ReminderHost(
                          child: UpdateHost(
                            navigatorContext: () => appRouter
                                .routerDelegate
                                .navigatorKey
                                .currentContext,
                            child: ScreenViewLogger(
                              router: appRouter,
                              analytics: analytics,
                              child: child!,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// When the app comes back to the foreground: reloads the daily state (a
/// session that crosses midnight shows the new day) and lets ads retry.
class _DailyRefresh extends StatefulWidget {
  const _DailyRefresh({required this.child});

  final Widget child;

  @override
  State<_DailyRefresh> createState() => _DailyRefreshState();
}

class _DailyRefreshState extends State<_DailyRefresh> {
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(
      onResume: () {
        unawaited(context.read<DailyCubit>().load());
        context.read<AdsService>().onResume();
      },
    );
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Gives every kit widget one shared tap feedback and reward sound source,
/// gated by the player's settings, instead of each widget's fallback.
class _KitScopes extends StatefulWidget {
  const _KitScopes({required this.child});

  final Widget child;

  @override
  State<_KitScopes> createState() => _KitScopesState();
}

class _KitScopesState extends State<_KitScopes> {
  // Players are shared (SfxVoiceBank), so one service serves the whole app.
  final AudioService _audio = FlameAudioService();
  late final GameFeedback _feedback = GameFeedback.fromSettings(
    context.read<SettingsCubit>(),
    audio: _audio,
    haptics: const SystemHapticsService(),
  );
  late final RewardSounds _sounds = RewardSounds.fromSettings(
    context.read<SettingsCubit>(),
    audio: _audio,
  );

  @override
  Widget build(BuildContext context) {
    return GameFeedbackScope(
      feedback: _feedback,
      child: RewardSoundsScope(sounds: _sounds, child: widget.child),
    );
  }
}
