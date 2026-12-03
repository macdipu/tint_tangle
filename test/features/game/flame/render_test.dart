import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/features/game/flame/effects/pour_timeline.dart';
import 'package:tint_tangle/features/game/flame/render/board_layout.dart';
import 'package:tint_tangle/features/game/flame/render/liquid_layer.dart';

void main() {
  group('BoardLayout', () {
    test('row sizes split bottles evenly', () {
      expect(BoardLayout.rowSizes(4), [4]);
      expect(BoardLayout.rowSizes(7), [4, 3]);
      expect(BoardLayout.rowSizes(11), [4, 4, 3]);
    });

    test('slots stay inside the area and scale is capped', () {
      const area = Rect.fromLTWH(0, 100, 400, 700);
      for (final n in [3, 6, 9, 12, 14]) {
        final slots = BoardLayout.compute(area: area, count: n);
        expect(slots, hasLength(n));
        for (final s in slots) {
          expect(s.scale, lessThanOrEqualTo(BoardLayout.maxScale));
          expect(s.mouth.dx, inInclusiveRange(area.left, area.right));
          expect(s.mouth.dy, inInclusiveRange(area.top, area.bottom));
        }
      }
    });

    test('empty count gives no slots', () {
      expect(BoardLayout.compute(area: Rect.zero, count: 0), isEmpty);
    });
  });

  group('PourTimeline', () {
    test('starts at rest and ends at rest', () {
      expect(const PourTimeline(0).pose, 0);
      expect(const PourTimeline(PourTimeline.total).pose, 0);
      expect(const PourTimeline(PourTimeline.total).isDone, isTrue);
    });

    test('is fully tilted while flowing', () {
      const mid = PourTimeline.approachDuration + PourTimeline.flowDuration / 2;
      expect(const PourTimeline(mid).pose, 1);
      expect(const PourTimeline(mid).streamOpacity, 1);
      expect(const PourTimeline(mid).flow, closeTo(0.5, 1e-9));
    });

    test('no stream before or after the flow', () {
      expect(const PourTimeline(0.1).streamOpacity, 0);
      expect(const PourTimeline(PourTimeline.total).streamOpacity, 0);
    });
  });

  group('LiquidLayer.fromColors', () {
    const a = Color(0xFFFF0000);
    const b = Color(0xFF00FF00);

    test('merges adjacent equal colors', () {
      final layers = LiquidLayer.fromColors([a, a, b, a]);
      expect(layers.map((l) => l.amount), [2, 1, 1]);
      expect(layers.map((l) => l.color), [a, b, a]);
    });

    test('empty input gives no layers', () {
      expect(LiquidLayer.fromColors(const []), isEmpty);
    });
  });
}
