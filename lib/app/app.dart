import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/app/router/app_router.dart';
import 'package:tint_tangle/core/constants/palette.dart';
import 'package:tint_tangle/data/repositories/cosmetics_repository.dart';
import 'package:tint_tangle/data/repositories/daily_repository.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/data/repositories/progress_repository.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/features/shop/cubit/cosmetics_cubit.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/services/ads/interstitial_policy.dart';
import 'package:tint_tangle/services/analytics/analytics_service.dart';

class TintTangleApp extends StatelessWidget {
  const TintTangleApp({
    required this.levels,
    required this.progress,
    required this.economy,
    required this.daily,
    required this.cosmetics,
    required this.ads,
    required this.interstitials,
    required this.analytics,
    required this.settings,
    super.key,
  });

  final LevelRepository levels;
  final ProgressRepository progress;
  final EconomyRepository economy;
  final DailyRepository daily;
  final CosmeticsRepository cosmetics;
  final AdsService ads;
  final InterstitialPolicy interstitials;
  final AnalyticsService analytics;
  final SettingsRepository settings;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<LevelRepository>.value(value: levels),
        RepositoryProvider<AdsService>.value(value: ads),
        RepositoryProvider<InterstitialPolicy>.value(value: interstitials),
        RepositoryProvider<AnalyticsService>.value(value: analytics),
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
              final cubit = DailyCubit(daily);
              unawaited(cubit.load());
              return cubit;
            },
          ),
          BlocProvider(
            create: (_) {
              final cubit = EconomyCubit(economy);
              unawaited(cubit.load());
              return cubit;
            },
          ),
          BlocProvider(
            create: (context) {
              final cubit = CosmeticsCubit(
                cosmetics,
                context.read<EconomyCubit>(),
              );
              unawaited(cubit.load());
              return cubit;
            },
          ),
        ],
        child: MaterialApp.router(
          title: 'Tint Tangle',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: TintPalette.backgroundBottom,
            colorScheme: ColorScheme.fromSeed(
              seedColor: TintPalette.uiPurple,
              brightness: Brightness.dark,
            ),
          ),
          routerConfig: appRouter,
          builder: (context, child) => _DailyRefresh(child: child!),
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
