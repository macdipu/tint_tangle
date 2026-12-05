import 'package:flutter/widgets.dart';
import 'package:tint_tangle/core/constants/palette.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// A small round flask of one liquid color with a count: "have/need" in an
/// order, or just "have" on the shelf.
class PotionChip extends StatelessWidget {
  const PotionChip({
    required this.color,
    required this.count,
    this.need,
    super.key,
  });

  final int color;
  final int count;

  /// When set, the chip reads count/need and dims while short.
  final int? need;

  @override
  Widget build(BuildContext context) {
    final liquid = TintPalette.liquid[color % TintPalette.liquid.length];
    final short = need != null && count < need!;
    return Semantics(
      label: need == null
          ? '$count ${TintPalette.symbols[color]} potions'
          : '$count of $need ${TintPalette.symbols[color]} potions',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Opacity(
            opacity: short ? 0.55 : 1,
            child: SizedBox.square(
              dimension: 30,
              child: CustomPaint(painter: _FlaskPainter(liquid)),
            ),
          ),
          Text(
            need == null ? '$count' : '$count/$need',
            style: GameTextStyles.badge.copyWith(
              fontSize: 12,
              color: short ? GameColors.textMuted : GameColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _FlaskPainter extends CustomPainter {
  _FlaskPainter(this.liquid);

  final Color liquid;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width * 0.38;
    final c = Offset(size.width / 2, size.height * 0.6);
    final body = Rect.fromCircle(center: c, radius: r);
    canvas
      ..drawRect(
        Rect.fromCenter(
          center: Offset(c.dx, size.height * 0.16),
          width: r * 0.7,
          height: size.height * 0.3,
        ),
        Paint()..color = const Color(0x88FFFFFF),
      )
      ..drawOval(
        body,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.4, -0.4),
            colors: [
              Color.lerp(liquid, const Color(0xFFFFFFFF), 0.35)!,
              liquid,
            ],
          ).createShader(body),
      )
      ..drawOval(
        body,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = GameColors.outline,
      )
      ..drawCircle(
        c.translate(-r * 0.35, -r * 0.35),
        r * 0.18,
        Paint()..color = const Color(0xCCFFFFFF),
      );
  }

  @override
  bool shouldRepaint(_FlaskPainter old) => old.liquid != liquid;
}
