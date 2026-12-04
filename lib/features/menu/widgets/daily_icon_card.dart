import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// A daily feature as a round glass orb with its state under it. When
/// [glowing] (something to collect or play) a warm halo breathes behind the
/// orb; the halo holds still under reduced motion. A null [onPressed] greys
/// the card out (already collected or done).
class DailyIconCard extends StatefulWidget {
  const DailyIconCard({
    required this.art,
    required this.title,
    required this.status,
    required this.onPressed,
    required this.semanticLabel,
    this.base = 'round_gold',
    this.glowing = false,
    this.badge,
    this.footer,
    this.size = 60,
    super.key,
  });

  /// Full asset path of the icon on the orb.
  final String art;

  /// Round button art in assets/images/ui.
  final String base;
  final String title;

  /// Short state line: a reward, "Done" or the time until the next one.
  final String status;
  final GamePressCallback? onPressed;
  final String semanticLabel;
  final bool glowing;
  final String? badge;

  /// Extra line under the status, such as the challenge streak flame.
  final Widget? footer;
  final double size;

  @override
  State<DailyIconCard> createState() => _DailyIconCardState();
}

class _DailyIconCardState extends State<DailyIconCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
    value: 1,
  );
  late final Animation<double> _glowOpacity = _glow.drive(
    Tween<double>(begin: 0.45, end: 1),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(DailyIconCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final breathe = widget.glowing && !GameMotion.reduced(context);
    if (breathe && !_glow.isAnimating) {
      _glow.repeat(reverse: true);
    } else if (!breathe && _glow.isAnimating) {
      _glow
        ..stop()
        ..value = 1;
    }
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final badge = widget.badge;
    return GamePressable(
      onPressed: widget.onPressed,
      semanticLabel: widget.semanticLabel,
      shadow: false,
      child: SizedBox(
        width: size + 28,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: size,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  if (widget.glowing)
                    Positioned.fill(
                      child: FadeTransition(
                        opacity: _glowOpacity,
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Color(0xCCFFD86B),
                                blurRadius: 18,
                                spreadRadius: 4,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  Positioned.fill(
                    child: Image.asset(
                      'assets/images/ui/${widget.base}.png',
                      excludeFromSemantics: true,
                    ),
                  ),
                  Align(
                    // The orb's face sits above its lip.
                    alignment: const Alignment(0, -0.07),
                    child: Image.asset(
                      widget.art,
                      width: size * 0.58,
                      height: size * 0.58,
                      excludeFromSemantics: true,
                    ),
                  ),
                  if (badge != null)
                    Positioned(
                      right: -size * 0.1,
                      top: -size * 0.08,
                      child: GameBadge(text: badge, height: size * 0.34),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GameTextStyles.badge.copyWith(fontSize: 13),
            ),
            Text(
              widget.status,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GameTextStyles.badge.copyWith(
                fontSize: 12,
                color: widget.glowing
                    ? GameColors.gold
                    : GameColors.textSecondary,
              ),
            ),
            ?widget.footer,
          ],
        ),
      ),
    );
  }
}
