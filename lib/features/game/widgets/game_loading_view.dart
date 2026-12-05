import 'package:flutter/widgets.dart';
import 'package:tint_tangle/features/zen/zen_rules.dart';
import 'package:tint_tangle/l10n/l10n.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Bubbling flask with a short tip while a level loads.
class GameLoadingView extends StatelessWidget {
  const GameLoadingView({required this.levelNumber, super.key});

  /// Picks the tip, so the same level always shows the same one.
  final int levelNumber;

  /// Loading tips, one picked by level number.
  static List<String> tips(AppLocalizations l10n) => [
    l10n.loadingTip1,
    l10n.loadingTip2,
    l10n.loadingTip3,
    l10n.loadingTip4,
    l10n.loadingTip5,
  ];

  @override
  Widget build(BuildContext context) => Center(
    child: GameLoader(
      label: switch (levelNumber) {
        0 => context.l10n.loadingDaily,
        ZenRules.level => context.l10n.loadingZen,
        _ => context.l10n.loadingLevel,
      },
      tip: tips(context.l10n)[levelNumber % 5],
    ),
  );
}
