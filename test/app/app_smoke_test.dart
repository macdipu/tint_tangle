import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/app/app.dart';
import 'package:tint_tangle/data/repositories/attempt_repository.dart';
import 'package:tint_tangle/data/repositories/daily_repository.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/data/repositories/progress_repository.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';
import 'package:tint_tangle/data/repositories/tips_repository.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/services/ads/interstitial_policy.dart';
import 'package:tint_tangle/services/analytics/analytics_service.dart';
import 'package:tint_tangle/services/audio/music_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

import '../helpers/test_catalog.dart';

/// Builds the whole app with fakes, so wiring at the root (blocs, kit
/// scopes, toast host, router) is checked by at least one test.
void main() {
  testWidgets('the app starts on the menu with the kit scopes', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      TintTangleApp(
        levels: const RuntimeLevelRepository(),
        progress: FakeProgressRepository(),
        ledger: Ledger(FakeEconomyRepository()),
        catalog: testCatalog(),
        daily: FakeDailyRepository(),
        ads: FakeAdsService(),
        interstitials: InterstitialPolicy(),
        analytics: FakeAnalyticsService(),
        settings: FakeSettingsRepository(),
        tips: FakeTipsRepository(),
        attempts: FakeAttemptRepository(),
        music: FakeMusicService(),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    final inside = find.byType(GamePressable).first;
    expect(inside, findsOneWidget);
    final context = tester.element(inside);
    expect(
      context.findAncestorWidgetOfExactType<GameFeedbackScope>(),
      isNotNull,
    );
    expect(
      context.findAncestorWidgetOfExactType<RewardSoundsScope>(),
      isNotNull,
    );
    expect(context.findAncestorWidgetOfExactType<GameMotionScope>(), isNotNull);
    expect(GameToastHost.maybeOf(context), isNotNull);
    expect(tester.takeException(), isNull);
  });
}
