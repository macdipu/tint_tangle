import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Shown after the last level: every level is done, more are coming, and
/// Zen Mode and the Daily Challenge keep the lab open meanwhile.
class MoreSoonPage extends StatelessWidget {
  const MoreSoonPage({super.key});

  @override
  Widget build(BuildContext context) {
    return GameScreen(
      title: 'All brewed!',
      onBack: () => context.go('/'),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: GamePanel(
              title: 'More soon',
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'You sorted all ${LevelPlan.lastLevel} levels. New '
                    'levels are on the way in an update.',
                    textAlign: TextAlign.center,
                    style: GameTextStyles.body,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Until then: endless calm levels in Zen Mode, the Daily '
                    'Challenge, and stars to collect on old levels.',
                    textAlign: TextAlign.center,
                    style: GameTextStyles.caption,
                  ),
                  const SizedBox(height: 14),
                  GameButton(
                    label: 'Zen Mode',
                    width: 240,
                    onPressed: () => context.go('/zen'),
                  ),
                  const SizedBox(height: 8),
                  GameButton(
                    label: 'Levels',
                    variant: GameButtonVariant.secondary,
                    width: 240,
                    onPressed: () => context.go('/levels'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
