import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/controls/game_toggle.dart';
import 'package:tint_tangle/ui_kit/feedback/game_feedback_scope.dart';
import 'package:tint_tangle/ui_kit/theme/game_colors.dart';
import 'package:tint_tangle/ui_kit/theme/game_text_styles.dart';

/// Settings row: [label] on the left, a [GameToggle] on the right. The whole
/// row is one big touch target and one screen-reader node ("Sound, on").
class GameToggleRow extends StatelessWidget {
  const GameToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.icon,
    this.liquid,
    super.key,
  });

  final String label;
  final bool value;

  /// Null disables the row.
  final ValueChanged<bool>? onChanged;

  /// Optional leading icon (for example a kit icon image).
  final Widget? icon;

  /// Potion colour of the toggle; defaults to the toggle's green.
  final Color? liquid;

  void _tap(BuildContext context) {
    GameFeedbackScope.of(context).tap();
    onChanged!(!value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    final toggle = GameToggle(
      value: value,
      onChanged: onChanged,
      liquid: liquid,
    );
    return MergeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // The toggle inside already carries the tap action and state.
        excludeFromSemantics: true,
        onTap: enabled ? () => _tap(context) : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                if (icon != null) ...[icon!, const SizedBox(width: 12)],
                Expanded(
                  child: Text(
                    label,
                    style: GameTextStyles.body.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: enabled
                          ? GameColors.textPrimary
                          : GameColors.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                toggle,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
