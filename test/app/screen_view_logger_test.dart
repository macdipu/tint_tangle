import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:tint_tangle/app/screen_view_logger.dart';
import 'package:tint_tangle/services/analytics/analytics_service.dart';

void main() {
  testWidgets('logs each new screen once, by route pattern', (tester) async {
    final analytics = FakeAnalyticsService();
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const SizedBox(),
          routes: [
            GoRoute(
              path: 'play/:level',
              builder: (context, state) => const SizedBox(),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      WidgetsApp.router(
        routerConfig: router,
        color: const Color(0xFF000000),
        builder: (context, child) => ScreenViewLogger(
          router: router,
          analytics: analytics,
          child: child!,
        ),
      ),
    );
    router.go('/play/57');
    await tester.pumpAndSettle();
    router.go('/play/58');
    await tester.pumpAndSettle();
    router.go('/');
    await tester.pumpAndSettle();

    expect(
      [for (final e in analytics.events) e.params['screen']],
      ['/', '/play/:level', '/'],
    );
  });
}
