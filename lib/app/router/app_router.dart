import 'package:go_router/go_router.dart';
import 'package:tint_tangle/features/game/view/game_page.dart';
import 'package:tint_tangle/features/menu/view/menu_page.dart';

final appRouter = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => const MenuPage()),
    GoRoute(
      path: '/play/:level',
      builder: (context, state) => GamePage(
        level: int.tryParse(state.pathParameters['level'] ?? '') ?? 1,
      ),
    ),
  ],
);
