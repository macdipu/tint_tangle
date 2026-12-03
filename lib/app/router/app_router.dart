import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:tint_tangle/features/game/view/game_page.dart';
import 'package:tint_tangle/features/level_select/view/level_select_page.dart';
import 'package:tint_tangle/features/menu/view/menu_page.dart';
import 'package:tint_tangle/features/settings/view/settings_page.dart';
import 'package:tint_tangle/features/shop/view/shop_page.dart';

// Every screen is a child of the menu so `context.go` keeps the menu under it
// and the Android back button returns there instead of closing the app.
final appRouter = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const MenuPage(),
      routes: [
        GoRoute(
          path: 'settings',
          builder: (context, state) => const SettingsPage(),
        ),
        GoRoute(path: 'shop', builder: (context, state) => const ShopPage()),
        GoRoute(
          path: 'levels',
          builder: (context, state) => const LevelSelectPage(),
        ),
        GoRoute(
          path: 'daily',
          builder: (context, state) => const GamePage(level: 0),
        ),
        GoRoute(
          path: 'play/:level',
          builder: (context, state) => GamePage(
            // Key forces a fresh bloc and game when moving to the next level.
            key: ValueKey(state.pathParameters['level']),
            level: int.tryParse(state.pathParameters['level'] ?? '') ?? 1,
          ),
        ),
      ],
    ),
  ],
);
