import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/app/router/app_router.dart';
import 'package:tint_tangle/ui_kit/navigation/game_route.dart';

void main() {
  GoRouter testRouter() => GoRouter(
    routes: [
      GoRoute(
        path: '/',
        pageBuilder: (context, state) => gamePage(state, const Text('menu')),
        routes: [
          GoRoute(
            path: 'shop',
            pageBuilder: (context, state) =>
                gamePage(state, const Text('shop')),
          ),
          GoRoute(
            path: 'popup',
            pageBuilder: (context, state) =>
                const GamePopupPage<void>(child: Text('popup')),
          ),
        ],
      ),
    ],
  );

  Future<GoRouter> pumpRouter(WidgetTester tester) async {
    final router = testRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    return router;
  }

  bool veilVisible(WidgetTester tester) => tester
      .widgetList<ColoredBox>(find.byType(ColoredBox))
      .any((b) => b.color == GameTransitionPage.veilColor);

  testWidgets('screens change through the purple veil', (tester) async {
    final router = await pumpRouter(tester);
    router.go('/shop');
    await tester.pump();
    await tester.pump(GameTransitionPage.duration ~/ 2);
    expect(veilVisible(tester), isTrue);

    await tester.pumpAndSettle();
    expect(find.text('shop'), findsOneWidget);
    expect(find.text('menu'), findsNothing);

    final routes = tester
        .widget<Navigator>(find.byType(Navigator))
        .pages
        .whereType<GameTransitionPage<void>>();
    expect(routes, hasLength(2));
  });

  testWidgets('Android back returns to the menu', (tester) async {
    final router = await pumpRouter(tester);
    router.go('/shop');
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('menu'), findsOneWidget);
    expect(find.text('shop'), findsNothing);
  });

  testWidgets('popups fade in over the screen below', (tester) async {
    final router = await pumpRouter(tester);
    router.go('/popup');
    await tester.pumpAndSettle();
    expect(find.text('popup'), findsOneWidget);
    // Not opaque: the menu stays painted under the popup.
    expect(find.text('menu'), findsOneWidget);
  });

  test('every app route uses a page builder, not the Material builder', () {
    final routes = <GoRoute>[];
    void collect(List<RouteBase> list) {
      for (final r in list) {
        if (r is GoRoute) routes.add(r);
        collect(r.routes);
      }
    }

    collect(appRouter.configuration.routes);
    expect(routes.map((r) => r.path), [
      '/',
      // Debug-only kit gallery; tests run in debug mode.
      'kit',
      'settings',
      'shop',
      'zen',
      'more-soon',
      'missions',
      'profile',
      'potions',
      'levels',
      'daily',
      'play/:level',
    ]);
    for (final r in routes) {
      expect(r.builder, isNull, reason: r.path);
      expect(r.pageBuilder, isNotNull, reason: r.path);
    }
  });
}
