import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tint_tangle/app/app.dart';
import 'package:tint_tangle/core/config/app_info.dart';
import 'package:tint_tangle/data/persistence/blob_store.dart';
import 'package:tint_tangle/data/repositories/attempt_repository.dart';
import 'package:tint_tangle/data/repositories/daily_repository.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/data/repositories/engagement_repository.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/data/repositories/potion_shop_repository.dart';
import 'package:tint_tangle/data/repositories/progress_repository.dart';
import 'package:tint_tangle/data/repositories/review_repository.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';
import 'package:tint_tangle/data/repositories/tips_repository.dart';
import 'package:tint_tangle/features/economy/economy_config.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/economy/ledger_analytics.dart';
import 'package:tint_tangle/features/economy/ledger_calm_store.dart';
import 'package:tint_tangle/features/review/review_prompter.dart';
import 'package:tint_tangle/features/store/catalog/catalog.dart';
import 'package:tint_tangle/services/ads/admob_ads_service.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/services/ads/analytics_ads_service.dart';
import 'package:tint_tangle/services/ads/interstitial_policy.dart';
import 'package:tint_tangle/services/analytics/analytics_service.dart';
import 'package:tint_tangle/services/notifications/local_reminder_service.dart';
import 'package:tint_tangle/services/notifications/reminder_service.dart';
import 'package:tint_tangle/services/review/review_service.dart';
import 'package:tint_tangle/services/updates/play_update_service.dart';
import 'package:tint_tangle/services/updates/update_service.dart';
import 'package:tint_tangle/ui_kit/theme/game_fonts.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GameFonts.registerLicense();
  // Portrait only, upright (matches AndroidManifest and iOS Info.plist).
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    // Crash reporting is wired in M6.
  };
  await EconomyConfig.load();
  final prefs = await SharedPreferences.getInstance();
  // Rewarded ads only exist on Android for now. Starting them must never
  // block or break launch, so init runs in the background.
  // Off unless built with --dart-define=ANALYTICS_ENABLED=true. Firebase
  // replaces the debug logger when google-services.json is added.
  const analyticsOn = bool.fromEnvironment('ANALYTICS_ENABLED');
  const analytics = analyticsOn
      ? DebugAnalyticsService()
      : NoAnalyticsService();
  // Every ad shown is logged by the wrapper, not by each caller.
  final ads = AnalyticsAdsService(
    !kIsWeb && Platform.isAndroid ? AdMobAdsService() : const NoAdsService(),
    analytics,
  );
  unawaited(ads.init());
  final blobs = BlobStore(
    prefs,
    onRecovery: (key, how) => unawaited(
      analytics.log(AnalyticsEvents.saveRecovered, {
        'key': key,
        'how': how.name,
      }),
    ),
  );
  // Loaded before the first frame so coins, items and Calm Hour are right
  // from the start (Calm Hour is read synchronously by the ad policy).
  final android = !kIsWeb && Platform.isAndroid;
  final ledger = Ledger(
    PrefsEconomyRepository(blobs),
    onEvent: LedgerAnalytics.to(analytics),
  );
  await ledger.load();
  runApp(
    TintTangleApp(
      levels: PackLevelRepository(),
      progress: PrefsProgressRepository(blobs),
      ledger: ledger,
      catalog: await Catalog.load(),
      daily: PrefsDailyRepository(blobs),
      potionShop: PrefsPotionShopRepository(blobs),
      engagement: PrefsEngagementRepository(blobs),
      ads: ads,
      interstitials: InterstitialPolicy(store: LedgerCalmStore(ledger)),
      analytics: analytics,
      settings: PrefsSettingsRepository(blobs),
      tips: PrefsTipsRepository(prefs),
      attempts: PrefsAttemptRepository(prefs),
      appInfo: await AppInfo.load(),
      // Android only for now, like ads; other platforms get the no-op ones.
      reminders: android ? LocalReminderService() : const NoReminderService(),
      updates: android ? const PlayUpdateService() : const NoUpdateService(),
      review: ReviewPrompter(
        android ? const PlayReviewService() : const NoReviewService(),
        PrefsReviewRepository(prefs),
      ),
    ),
  );
}
