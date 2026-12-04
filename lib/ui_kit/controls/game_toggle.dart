import 'package:flutter/widgets.dart';
import 'package:tint_tangle/core/constants/palette.dart';
import 'package:tint_tangle/ui_kit/controls/toggle_vial_painter.dart';
import 'package:tint_tangle/ui_kit/feedback/game_feedback_scope.dart';
import 'package:tint_tangle/ui_kit/motion/game_motion.dart';

/// On/off control that replaces `Switch`: a glass vial in a brass band that
/// fills with potion when on and drains when off, with a brass knob that
/// slides across.
///
/// Controlled: shows [value] and reports taps through [onChanged]; the
/// parent decides. A null [onChanged] disables it (greyed, ignores taps).
class GameToggle extends StatefulWidget {
  const GameToggle({
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    this.liquid,
    this.width = 76,
    super.key,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;

  /// Read by screen readers; leave null when a surrounding row gives the
  /// label (see `GameToggleRow`).
  final String? semanticLabel;

  /// Potion colour when on, from [TintPalette.liquid]. Defaults to the
  /// green potion, so "on" reads as a full flask.
  final Color? liquid;

  Color get _liquid => liquid ?? TintPalette.liquid[3];

  /// Height follows at 0.55 of the width.
  final double width;

  static const _duration = Duration(milliseconds: 260);

  @override
  State<GameToggle> createState() => _GameToggleState();
}

class _GameToggleState extends State<GameToggle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fill = AnimationController(
    vsync: this,
    value: widget.value ? 1 : 0,
  );
  late ToggleVialPainter _painter = ToggleVialPainter(
    progress: _fill,
    liquid: widget._liquid,
  );

  @override
  void didUpdateWidget(GameToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.liquid != widget.liquid) {
      _painter = ToggleVialPainter(progress: _fill, liquid: widget._liquid);
    }
    if (oldWidget.value != widget.value) {
      _fill.animateTo(
        widget.value ? 1 : 0,
        duration: GameMotion.duration(context, GameToggle._duration),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  void _tap() {
    final onChanged = widget.onChanged;
    if (onChanged == null) return;
    GameFeedbackScope.of(context).tap();
    onChanged(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;
    // Own layer: the pour repaints only the vial, not the settings row.
    Widget vial = RepaintBoundary(
      child: CustomPaint(
        size: Size(widget.width, widget.width * 0.55),
        painter: _painter,
      ),
    );
    if (!enabled) vial = Opacity(opacity: 0.55, child: _greyed(vial));
    return Semantics(
      container: true,
      toggled: widget.value,
      enabled: enabled,
      label: widget.semanticLabel,
      onTap: enabled ? _tap : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: enabled ? _tap : null,
        child: vial,
      ),
    );
  }

  static Widget _greyed(Widget child) => ColorFiltered(
    // Luminance-weighted greyscale.
    colorFilter: const ColorFilter.matrix([
      0.2126, 0.7152, 0.0722, 0, 0, //
      0.2126, 0.7152, 0.0722, 0, 0, //
      0.2126, 0.7152, 0.0722, 0, 0, //
      0, 0, 0, 1, 0, //
    ]),
    child: child,
  );
}
