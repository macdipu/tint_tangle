import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/theme/game_colors.dart';
import 'package:tint_tangle/ui_kit/theme/game_text_styles.dart';

/// Dims [child] under a brass padlock and blocks its touches while
/// [locked]. [reason] says what unlocks it ("Level 20").
class LockOverlay extends StatelessWidget {
  const LockOverlay({
    required this.child,
    this.locked = true,
    this.reason,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.lockedLabel = 'Locked',
    super.key,
  });

  static const padlockAsset = 'assets/images/kit/padlock.png';

  final Widget child;
  final bool locked;
  final String? reason;
  final BorderRadius borderRadius;

  /// Screen reader word for the lock, so it can come from ARB later.
  final String lockedLabel;

  @override
  Widget build(BuildContext context) {
    if (!locked) return child;
    final reason = this.reason;
    return Semantics(
      label: reason == null ? lockedLabel : '$lockedLabel, $reason',
      excludeSemantics: true,
      child: Stack(
        children: [
          AbsorbPointer(child: child),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: GameColors.scrim,
                borderRadius: borderRadius,
              ),
              child: LayoutBuilder(
                builder: (context, box) {
                  final lock = (box.biggest.shortestSide * 0.45).clamp(
                    16.0,
                    96.0,
                  );
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(padlockAsset, width: lock, height: lock),
                        if (reason != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              reason,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: GameTextStyles.badge.copyWith(
                                fontSize: (lock * 0.3).clamp(10.0, 18.0),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
