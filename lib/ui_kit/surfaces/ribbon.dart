import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/surfaces/surface_art.dart';
import 'package:tint_tangle/ui_kit/theme/game_text_styles.dart';

/// Banner title with folded ends. The band stretches with the text; the
/// ends keep their shape. Long titles shrink to fit instead of wrapping.
class Ribbon extends StatelessWidget {
  const Ribbon(this.text, {this.style, this.minWidth = 180, super.key});

  final String text;

  /// Defaults to the outlined heading style.
  final TextStyle? style;

  final double minWidth;

  static const double height = SurfaceArt.ribbonHeight;

  // The 9-slice ends must fit side by side.
  static final double _sliceMin =
      SurfaceArt.ribbonSize.width - SurfaceArt.ribbonCenterSlice.width;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      label: text,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: math.max(minWidth, _sliceMin)),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage(SurfaceArt.ribbon),
              centerSlice: SurfaceArt.ribbonCenterSlice,
              scale: SurfaceArt.pixelRatio,
              fit: BoxFit.fill,
            ),
          ),
          child: SizedBox(
            height: height,
            // The band is the top 4..44 of the art; the rest is the tails.
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                SurfaceArt.ribbonEnd,
                4,
                SurfaceArt.ribbonEnd,
                16,
              ),
              child: Center(
                widthFactor: 1,
                child: DefaultTextStyle(
                  // Reset: outside a Material the inherited style underlines.
                  style: GameTextStyles.body,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      text,
                      maxLines: 1,
                      softWrap: false,
                      textAlign: TextAlign.center,
                      style:
                          style ??
                          GameTextStyles.heading.copyWith(fontSize: 22),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
