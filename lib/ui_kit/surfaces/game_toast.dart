import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/feedback/game_feedback_scope.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_toast_host.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_toast_icon.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_toast_request.dart';
import 'package:tint_tangle/ui_kit/surfaces/surface_art.dart';
import 'package:tint_tangle/ui_kit/theme/game_colors.dart';
import 'package:tint_tangle/ui_kit/theme/game_text_styles.dart';

/// Small glass-and-brass banner with an icon, a short message and at most
/// one action. Replaces SnackBar. [GameToastHost] places and times it; use
/// [GameToast.show] from anywhere below the host.
class GameToast extends StatelessWidget {
  const GameToast({
    required this.message,
    this.icon = GameToastIcon.info,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String message;
  final GameToastIcon icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  static const double maxWidth = 440;

  /// Shows [message] in the nearest [GameToastHost], replacing any toast
  /// already shown. Returns false when there is no host above [context].
  static bool show(
    BuildContext context, {
    required String message,
    GameToastIcon icon = GameToastIcon.info,
    String? actionLabel,
    VoidCallback? onAction,
    Duration? duration,
  }) {
    final host = GameToastHost.maybeOf(context);
    if (host == null) return false;
    host.show(
      GameToastRequest(
        message: message,
        icon: icon,
        actionLabel: actionLabel,
        onAction: onAction,
        duration: duration,
        owner: context,
      ),
    );
    return true;
  }

  /// Hides the current toast of the nearest host, if any.
  static void hide(BuildContext context) =>
      GameToastHost.maybeOf(context)?.hide();

  // Built once: toasts are rebuilt every frame while they slide.
  static const _decoration = BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xF23D1C6B), Color(0xF21C0936)],
    ),
    borderRadius: BorderRadius.all(Radius.circular(18)),
    border: Border.fromBorderSide(
      BorderSide(color: GameColors.brassLight, width: 2.5),
    ),
    boxShadow: [
      BoxShadow(color: GameColors.shadow, offset: Offset(1, 4), blurRadius: 6),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final label = actionLabel;
    final action = onAction;
    return Semantics(
      container: true,
      liveRegion: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        child: DecoratedBox(
          decoration: _decoration,
          child: DefaultTextStyle(
            // Reset: the host sits above any Material, where the inherited
            // style is the yellow underlined warning style.
            style: GameTextStyles.body,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: Image.asset(
                      icon.asset,
                      width: SurfaceArt.toastIconSize,
                      height: SurfaceArt.toastIconSize,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GameTextStyles.body,
                    ),
                  ),
                  if (label != null && action != null) ...[
                    const SizedBox(width: 10),
                    _ToastAction(label: label, onTap: action),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small gold pill in the candy-button look.
class _ToastAction extends StatefulWidget {
  const _ToastAction({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  State<_ToastAction> createState() => _ToastActionState();
}

class _ToastActionState extends State<_ToastAction> {
  bool _down = false;

  static const _face = BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFFFE08A), GameColors.gold, GameColors.goldDark],
      stops: [0, 0.5, 1],
    ),
    borderRadius: BorderRadius.all(Radius.circular(14)),
    border: Border.fromBorderSide(
      BorderSide(color: Color(0xFF7A4300), width: 2),
    ),
    boxShadow: [BoxShadow(color: Color(0xFF7A4300), offset: Offset(0, 3))],
  );

  void _setDown(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  void _tap() {
    GameFeedbackScope.of(context).tap();
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      onTap: _tap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setDown(true),
        onTapCancel: () => _setDown(false),
        onTapUp: (_) => _setDown(false),
        onTap: _tap,
        child: AnimatedScale(
          scale: _down ? 0.92 : 1,
          duration: const Duration(milliseconds: 90),
          child: DecoratedBox(
            decoration: _face,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                widget.label,
                maxLines: 1,
                style: GameTextStyles.badge.copyWith(fontSize: 15),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
