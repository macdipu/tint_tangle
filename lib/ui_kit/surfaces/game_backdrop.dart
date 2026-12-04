import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/theme/game_colors.dart';

/// Dim + blur behind popups and sheets, faded by the route [animation].
///
/// The blur filter is built once; only its opacity animates, so a popup
/// opening does not allocate a new filter every frame. It ignores pointers,
/// so taps fall through to the route's barrier (dismiss on tap outside).
class GameBackdrop extends StatelessWidget {
  const GameBackdrop({required this.animation, required this.child, super.key});

  final Animation<double> animation;
  final Widget child;

  static final _blur = ImageFilter.blur(sigmaX: 6, sigmaY: 6);

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: FadeTransition(
              opacity: animation,
              child: BackdropFilter(
                filter: _blur,
                child: const ColoredBox(color: GameColors.scrim),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
