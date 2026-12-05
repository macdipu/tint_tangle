import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:tint_tangle/features/engagement/view/missions_page.dart';
import 'package:tint_tangle/features/game/view/game_page.dart';
import 'package:tint_tangle/features/level_select/view/level_select_page.dart';
import 'package:tint_tangle/features/menu/view/menu_page.dart';
import 'package:tint_tangle/features/potion_shop/view/potion_shop_page.dart';
import 'package:tint_tangle/features/profile/view/profile_page.dart';
import 'package:tint_tangle/features/settings/view/settings_page.dart';
import 'package:tint_tangle/features/store/view/store_page.dart';
import 'package:tint_tangle/features/zen/view/more_soon_page.dart';
import 'package:tint_tangle/features/zen/zen_rules.dart';
import 'package:tint_tangle/ui_kit/gallery/kit_gallery_page.dart';
import 'package:tint_tangle/ui_kit/navigation/game_route.dart';

// Every screen is a child of the menu so `context.go` keeps the menu under it
// and the Android back button returns there instead of closing the app.
// pageBuilder + gamePage swaps the Material slide for the game transition.
final appRouter = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      pageBuilder: (context, state) => gamePage(state, const MenuPage()),
      routes: [
        // Debug builds only: the kit gallery (M9a G1).
        if (kDebugMode)
          GoRoute(
            path: 'kit',
            pageBuilder: (context, state) =>
                gamePage(state, const KitGalleryPage()),
          ),
        GoRoute(
          path: 'settings',
          pageBuilder: (context, state) =>
              gamePage(state, const SettingsPage()),
        ),
        GoRoute(
          path: 'shop',
          pageBuilder: (context, state) => gamePage(state, const StorePage()),
        ),
        GoRoute(
          path: 'zen',
          pageBuilder: (context, state) => gamePage(
            state,
            GamePage(
              // Each next Zen level comes with a new n: a fresh bloc and game.
              key: ValueKey('zen:${state.uri.queryParameters['n']}'),
              level: ZenRules.level,
            ),
          ),
        ),
        GoRoute(
          path: 'more-soon',
          pageBuilder: (context, state) =>
              gamePage(state, const MoreSoonPage()),
        ),
        GoRoute(
          path: 'missions',
          pageBuilder: (context, state) =>
              gamePage(state, const MissionsPage()),
        ),
        GoRoute(
          path: 'profile',
          pageBuilder: (context, state) => gamePage(state, const ProfilePage()),
        ),
        GoRoute(
          path: 'potions',
          pageBuilder: (context, state) =>
              gamePage(state, const PotionShopPage()),
        ),
        GoRoute(
          path: 'levels',
          pageBuilder: (context, state) =>
              gamePage(state, const LevelSelectPage()),
        ),
        GoRoute(
          path: 'daily',
          pageBuilder: (context, state) =>
              gamePage(state, const GamePage(level: 0)),
        ),
        GoRoute(
          path: 'play/:level',
          pageBuilder: (context, state) => gamePage(
            state,
            GamePage(
              // Key forces a fresh bloc and game when moving to the next level.
              key: ValueKey(state.pathParameters['level']),
              level: int.tryParse(state.pathParameters['level'] ?? '') ?? 1,
            ),
          ),
        ),
      ],
    ),
  ],
);
