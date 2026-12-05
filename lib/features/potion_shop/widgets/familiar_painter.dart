import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:tint_tangle/features/potion_shop/familiar.dart';

/// Draws the familiar from shapes (ADR-0002: art comes from code). Each
/// kind has its own colors and ears; later stages are bigger and wear a
/// little wizard hat. [asleep] closes its eyes (it naps, never sulks).
class FamiliarPainter extends CustomPainter {
  FamiliarPainter({
    required this.kind,
    required this.stage,
    this.asleep = false,
  });

  final FamiliarKind kind;
  final int stage;
  final bool asleep;

  static const _ink = Color(0xFF1E0838);

  (Color, Color) get _colors => switch (kind) {
    FamiliarKind.owl => (const Color(0xFFB48A5A), const Color(0xFFF3DDB8)),
    FamiliarKind.cat => (const Color(0xFF5B5470), const Color(0xFFD8D0EA)),
    FamiliarKind.slime => (const Color(0xFF3BB961), const Color(0xFFB9F5C8)),
    FamiliarKind.fox => (const Color(0xFFE8752A), const Color(0xFFFFF1E0)),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final (fur, belly) = _colors;
    final scale = 0.62 + 0.1 * stage;
    final r = size.shortestSide * 0.32 * scale;
    final c = Offset(size.width / 2, size.height - r * 1.05);
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = _ink;

    // Shadow on the shelf.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(c.dx, c.dy + r * 0.98),
        width: r * 1.8,
        height: r * 0.3,
      ),
      Paint()..color = const Color(0x55000000),
    );

    _ears(canvas, c, r, fur, ink);

    final body = kind == FamiliarKind.slime
        ? Rect.fromCenter(
            center: c.translate(0, r * 0.2),
            width: r * 2.2,
            height: r * 1.6,
          )
        : Rect.fromCircle(center: c, radius: r);
    canvas
      ..drawOval(
        body,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.45, -0.5),
            radius: 0.9,
            colors: [Color.lerp(fur, const Color(0xFFFFFFFF), 0.3)!, fur],
          ).createShader(body),
      )
      ..drawOval(body, ink)
      ..drawOval(
        Rect.fromCenter(
          center: c.translate(0, r * 0.45),
          width: r * 1.1,
          height: r * 0.8,
        ),
        Paint()..color = belly.withValues(alpha: 0.85),
      );

    // Eyes.
    for (final dx in [-0.38, 0.38]) {
      final e = c.translate(dx * r, -r * 0.1);
      if (asleep) {
        canvas.drawArc(
          Rect.fromCircle(center: e, radius: r * 0.14),
          0.2,
          pi - 0.4,
          false,
          ink,
        );
      } else {
        canvas
          ..drawCircle(e, r * 0.17, Paint()..color = const Color(0xFFFFFFFF))
          ..drawCircle(
            e.translate(r * 0.03, r * 0.02),
            r * 0.1,
            Paint()..color = _ink,
          )
          ..drawCircle(
            e.translate(-r * 0.02, -r * 0.05),
            r * 0.04,
            Paint()..color = const Color(0xFFFFFFFF),
          );
      }
    }
    // Beak or smile.
    if (kind == FamiliarKind.owl) {
      final p = Path()
        ..moveTo(c.dx - r * 0.1, c.dy + r * 0.08)
        ..lineTo(c.dx + r * 0.1, c.dy + r * 0.08)
        ..lineTo(c.dx, c.dy + r * 0.26)
        ..close();
      canvas.drawPath(p, Paint()..color = const Color(0xFFFFB020));
    } else {
      canvas.drawArc(
        Rect.fromCenter(
          center: c.translate(0, r * 0.12),
          width: r * 0.3,
          height: r * 0.2,
        ),
        0.3,
        pi - 0.6,
        false,
        ink,
      );
    }

    if (stage >= 2) _hat(canvas, c, r);
  }

  void _ears(Canvas canvas, Offset c, double r, Color fur, Paint ink) {
    if (kind == FamiliarKind.slime) return;
    for (final side in [-1.0, 1.0]) {
      final base = c.translate(side * r * 0.55, -r * 0.65);
      final tip = c.translate(
        side * r * (kind == FamiliarKind.owl ? 0.75 : 0.7),
        -r * (kind == FamiliarKind.fox ? 1.45 : 1.25),
      );
      final p = Path()
        ..moveTo(base.dx - side * r * 0.3, base.dy + r * 0.1)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(base.dx + side * r * 0.25, base.dy + r * 0.2)
        ..close();
      canvas
        ..drawPath(p, Paint()..color = fur)
        ..drawPath(p, ink);
    }
  }

  void _hat(Canvas canvas, Offset c, double r) {
    final brimY = c.dy - r * 0.82;
    final hat = Path()
      ..moveTo(c.dx - r * 0.45, brimY)
      ..lineTo(c.dx + r * 0.2, brimY - r * 1.0)
      ..lineTo(c.dx + r * 0.45, brimY)
      ..close();
    canvas
      ..drawPath(hat, Paint()..color = const Color(0xFF5A2BA8))
      ..drawPath(
        hat,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = _ink,
      )
      ..drawOval(
        Rect.fromCenter(
          center: Offset(c.dx, brimY),
          width: r * 1.2,
          height: r * 0.22,
        ),
        Paint()..color = const Color(0xFF3E1B7A),
      )
      ..drawCircle(
        Offset(c.dx + r * 0.05, brimY - r * 0.45),
        r * 0.07,
        Paint()..color = const Color(0xFFFFD34D),
      );
  }

  @override
  bool shouldRepaint(FamiliarPainter old) =>
      old.kind != kind || old.stage != stage || old.asleep != asleep;
}
