import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Bubbling flask with a short tip while a level loads.
class GameLoadingView extends StatelessWidget {
  const GameLoadingView({required this.levelNumber, super.key});

  /// Picks the tip, so the same level always shows the same one.
  final int levelNumber;

  static const tips = [
    'Pour onto the same colour',
    'An empty bottle takes any colour',
    'Fewer pours earn more stars',
    'Stuck? An extra bottle opens the way',
    'Plan a few pours ahead',
  ];

  @override
  Widget build(BuildContext context) => Center(
    child: GameLoader(
      label: levelNumber == 0 ? 'Brewing the daily' : 'Brewing level',
      tip: tips[levelNumber % tips.length],
    ),
  );
}
