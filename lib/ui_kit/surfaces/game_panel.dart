import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_panel_style.dart';
import 'package:tint_tangle/ui_kit/surfaces/ribbon.dart';
import 'package:tint_tangle/ui_kit/surfaces/surface_art.dart';
import 'package:tint_tangle/ui_kit/theme/game_text_styles.dart';

/// A lab panel (wood + parchment or brass + glass) that stretches to any
/// size, with an optional [Ribbon] title over its top edge. Replaces Card
/// and plain Containers (§14.3).
class GamePanel extends StatelessWidget {
  const GamePanel({
    required this.child,
    this.style = GamePanelStyle.brass,
    this.title,
    this.padding = const EdgeInsets.all(12),
    this.semanticsLabel,
    super.key,
  });

  final Widget child;
  final GamePanelStyle style;

  /// Shown on a ribbon that overlaps the top frame.
  final String? title;

  /// Space between the inside of the frame and [child].
  final EdgeInsets padding;

  /// Read by screen readers for the whole panel; the title is read anyway.
  final String? semanticsLabel;

  /// How far the ribbon rises above the panel's frame.
  static const double ribbonOverlap = SurfaceArt.ribbonHeight / 2;

  /// The 9-slice corners must fit, so the panel never gets smaller.
  static final double minSize =
      SurfaceArt.panelSize.width - SurfaceArt.panelCenterSlice.width;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    Widget panel = ConstrainedBox(
      constraints: BoxConstraints(minWidth: minSize, minHeight: minSize),
      child: DecoratedBox(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(style.asset),
            centerSlice: SurfaceArt.panelCenterSlice,
            scale: SurfaceArt.pixelRatio,
            fit: BoxFit.fill,
          ),
        ),
        child: Padding(
          padding:
              const EdgeInsets.all(SurfaceArt.panelFrame) +
              padding +
              // Keep content clear of the ribbon's lower half.
              EdgeInsets.only(top: title == null ? 0 : ribbonOverlap - 12),
          child: DefaultTextStyle(
            // Not merge: outside a Material the inherited style is the yellow
            // underlined "missing Material" warning style.
            style: GameTextStyles.body.copyWith(color: style.textColor),
            child: child,
          ),
        ),
      ),
    );

    if (title != null) {
      panel = Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: ribbonOverlap),
            child: panel,
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Center(child: Ribbon(title)),
          ),
        ],
      );
    }

    return Semantics(container: true, label: semanticsLabel, child: panel);
  }
}
