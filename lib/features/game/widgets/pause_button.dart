import 'package:flutter/widgets.dart';
import 'package:tint_tangle/l10n/l10n.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Round purple pause button for the game HUD. Built like the kit's
/// RoundIconButton, but its glyph lives with the game art in
/// assets/images/kit rather than the shared icon set.
class PauseButton extends StatelessWidget {
  const PauseButton({required this.onPressed, this.size = 48, super.key});

  static const asset = 'assets/images/kit/icon_pause.png';

  // The face sits above the lip, so the icon centres a little above middle.
  static const _faceCenter = Alignment(0, -0.07);

  final GamePressCallback? onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GamePressable(
      onPressed: onPressed,
      semanticLabel: context.l10n.pause,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset('assets/images/ui/round_purple.png'),
            ),
            Align(
              alignment: _faceCenter,
              child: Image.asset(
                asset,
                width: size * 0.56,
                height: size * 0.56,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
