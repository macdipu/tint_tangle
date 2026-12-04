import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/buttons/game_pressable.dart';
import 'package:tint_tangle/ui_kit/tags/game_badge.dart';

/// Round candy button with an icon: the kit's IconButton (back, pause,
/// settings, close, game helpers).
///
/// [icon] names a file in assets/images/icons, [base] one of the round
/// button sprites in assets/images/ui. [badge] pins a [GameBadge] to the
/// top-right corner (counts, prices).
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    required this.icon,
    required this.onPressed,
    this.base = 'round_purple',
    this.size = 56,
    this.badge,
    this.semanticLabel,
    super.key,
  });

  // The face sits above the lip, so the icon centres a little above middle.
  static const _faceCenter = Alignment(0, -0.07);

  final String icon;
  final String base;
  final double size;
  final GamePressCallback? onPressed;
  final String? badge;

  /// Read by screen readers; defaults to the icon name ("settings").
  final String? semanticLabel;

  String get _semantics {
    final name =
        semanticLabel ?? icon.replaceFirst('icon_', '').replaceAll('_', ' ');
    final badge = this.badge;
    return badge == null ? name : '$name, $badge';
  }

  @override
  Widget build(BuildContext context) {
    final badge = this.badge;
    return GamePressable(
      onPressed: onPressed,
      semanticLabel: _semantics,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(child: Image.asset('assets/images/ui/$base.png')),
            Align(
              alignment: _faceCenter,
              child: Image.asset(
                'assets/images/icons/$icon.png',
                width: size * 0.56,
                height: size * 0.56,
              ),
            ),
            if (badge != null)
              Positioned(
                right: -size * 0.06,
                top: -size * 0.06,
                child: GameBadge(text: badge, height: size * 0.36),
              ),
          ],
        ),
      ),
    );
  }
}
