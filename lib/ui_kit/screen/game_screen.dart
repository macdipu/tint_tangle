import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/screen/game_back_button.dart';
import 'package:tint_tangle/ui_kit/surfaces/ribbon.dart';
import 'package:tint_tangle/ui_kit/theme/game_colors.dart';
import 'package:tint_tangle/ui_kit/theme/game_text_styles.dart';

/// Frame for every screen that is not the board: lab background, a top bar
/// with a back button, a ribbon title and optional counters, then [child].
///
/// Replaces Scaffold + AppBar so all screens share one game look (§14).
class GameScreen extends StatelessWidget {
  const GameScreen({
    required this.title,
    required this.child,
    this.onBack,
    this.trailing = const [],
    this.background = 'assets/images/backgrounds/bg_lab.png',
    super.key,
  });

  final String title;
  final Widget child;

  /// Back button action; null hides the button.
  final VoidCallback? onBack;

  /// Widgets at the right of the top bar, usually counters.
  final List<Widget> trailing;

  /// Background image asset (the equipped background where it applies).
  final String background;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: GameColors.background,
      child: DecoratedBox(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(background),
            fit: BoxFit.cover,
          ),
        ),
        // Pages are not inside Material, so set the text style here once.
        child: DefaultTextStyle(
          style: GameTextStyles.body,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 56,
                        child: onBack == null
                            ? null
                            : GameBackButton(onPressed: onBack!),
                      ),
                      Expanded(child: Center(child: Ribbon(title))),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 56),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: trailing,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
