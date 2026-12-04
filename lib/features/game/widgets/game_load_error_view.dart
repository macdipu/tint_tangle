import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Friendly panel when a level fails to load, with a way back to the menu.
/// The error itself is only shown in debug builds.
class GameLoadErrorView extends StatelessWidget {
  const GameLoadErrorView({required this.onMenu, this.error, super.key});

  final VoidCallback onMenu;
  final Object? error;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: GamePanel(
        title: 'Oops!',
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'This potion would not brew.',
              textAlign: TextAlign.center,
              style: GameTextStyles.body,
            ),
            if (kDebugMode && error != null) ...[
              const SizedBox(height: 8),
              Text(
                '$error',
                textAlign: TextAlign.center,
                style: GameTextStyles.caption,
              ),
            ],
            const SizedBox(height: 16),
            GameButton(label: 'Menu', onPressed: onMenu),
          ],
        ),
      ),
    ),
  );
}
