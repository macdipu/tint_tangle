import 'package:flutter/widgets.dart';
import 'package:tint_tangle/core/constants/palette.dart';
import 'package:tint_tangle/ui_kit/controls/progress_tube_painter.dart';
import 'package:tint_tangle/ui_kit/motion/game_motion.dart';
import 'package:tint_tangle/ui_kit/theme/game_text_styles.dart';

/// Progress bar that replaces `LinearProgressIndicator`: a glass tube with
/// brass caps that fills with potion (chapter progress, chest timers,
/// milestone bars).
///
/// [value] is clamped to 0..1. Changes pour in smoothly and the liquid front
/// sloshes for a moment, then settles (no endless ticker); under reduced
/// motion the pour is short and the slosh is off. Takes the full width it is
/// given, like the bar it replaces.
class ProgressTube extends StatefulWidget {
  const ProgressTube({
    required this.value,
    this.color,
    this.label,
    this.semanticLabel,
    this.height = 30,
    this.fillOnAppear = true,
    super.key,
  });

  /// Fill fraction; values outside 0..1 (and NaN) are clamped.
  final double value;

  /// Potion colour from [TintPalette.liquid]. Defaults to green.
  final Color? color;

  /// Short text drawn inside the tube, for example "12/20".
  final String? label;

  /// What the bar measures, for screen readers ("Chapter 2 progress").
  final String? semanticLabel;

  final double height;

  /// Pour from empty when first shown, so the bar never just appears.
  final bool fillOnAppear;

  static const _fillDuration = Duration(milliseconds: 700);
  static const _sloshDuration = Duration(milliseconds: 1600);

  @override
  State<ProgressTube> createState() => _ProgressTubeState();
}

double _clamp(double v) => v.isNaN ? 0 : v.clamp(0.0, 1.0);

class _ProgressTubeState extends State<ProgressTube>
    with TickerProviderStateMixin {
  late final AnimationController _fill = AnimationController(
    vsync: this,
    value: widget.fillOnAppear ? 0 : _clamp(widget.value),
  );
  // Starts at its end: a tube shown without a change is still.
  late final AnimationController _slosh = AnimationController(
    vsync: this,
    duration: ProgressTube._sloshDuration,
    value: 1,
  );
  late ProgressTubePainter _painter = _makePainter();
  var _started = false;

  ProgressTubePainter _makePainter() => ProgressTubePainter(
    fill: _fill,
    slosh: _slosh,
    liquid: widget.color ?? TintPalette.liquid[3],
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Needs MediaQuery for reduced motion, so it cannot run in initState.
    if (!_started) {
      _started = true;
      if (widget.fillOnAppear) _pourTo(_clamp(widget.value));
    }
  }

  @override
  void didUpdateWidget(ProgressTube oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.color != widget.color) _painter = _makePainter();
    final target = _clamp(widget.value);
    if (target != _clamp(oldWidget.value)) _pourTo(target);
  }

  void _pourTo(double target) {
    if (_fill.value == target) return;
    _fill.animateTo(
      target,
      duration: GameMotion.duration(context, ProgressTube._fillDuration),
      curve: Curves.easeOutCubic,
    );
    if (!GameMotion.reduced(context)) _slosh.forward(from: 0);
  }

  @override
  void dispose() {
    _fill.dispose();
    _slosh.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = _clamp(widget.value);
    final label = widget.label;
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      value: label ?? '${(target * 100).round()}%',
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _painter,
            child: label == null
                ? null
                : ExcludeSemantics(
                    child: Center(
                      child: Text(
                        label,
                        maxLines: 1,
                        style: GameTextStyles.badge.copyWith(
                          fontSize: widget.height * 0.48,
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
