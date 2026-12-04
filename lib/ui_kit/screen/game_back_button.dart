import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/buttons/game_pressable.dart';
import 'package:tint_tangle/ui_kit/screen/back_chevron_painter.dart';

/// Round candy back button used by every GameScreen.
class GameBackButton extends StatelessWidget {
  const GameBackButton({
    required this.onPressed,
    this.size = 52,
    this.semanticLabel = 'Back',
    super.key,
  });

  final VoidCallback onPressed;
  final double size;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return GamePressable(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('assets/images/ui/round_purple.png'),
            const CustomPaint(painter: BackChevronPainter()),
          ],
        ),
      ),
    );
  }
}
