import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/features/game/flame/effects/pour_timeline.dart';
import 'package:tint_tangle/features/game/flame/render/bottle_geometry.dart';
import 'package:tint_tangle/features/game/flame/render/tilted_liquid.dart';

typedef _G = BottleGeometry;

void main() {
  test('upright: levels match the drawn column', () {
    final t = TiltedLiquid()..tilt(0);
    for (final units in [0.5, 1.0, 2.0, 3.5, 4.0]) {
      expect(
        t.levelFor(units),
        closeTo(_G.liquidBottom - units * _G.layerHeight, 0.01),
      );
    }
  });

  test('tilted: more liquid stands higher; levels move as it tips', () {
    final t = TiltedLiquid()..tilt(-PourTimeline.maxTilt);
    final one = t.levelFor(1);
    final two = t.levelFor(2);
    final three = t.levelFor(3);
    expect(two, lessThan(one));
    expect(three, lessThan(two));
    // Tipped, the same amount spreads along the body, so it stands lower
    // than the upright column would.
    expect(one, isNot(closeTo(_G.liquidBottom - _G.layerHeight, 1)));
    expect(one, inInclusiveRange(t.topY, t.bottomY));
  });

  test('empty sits at the bottom; a span covers the glass at a level', () {
    final t = TiltedLiquid()..tilt(0.5);
    expect(t.levelFor(0), t.bottomY);
    final span = [0.0, 0.0];
    expect(t.spanAt(t.levelFor(2), span), isTrue);
    expect(span[1] - span[0], greaterThan(100));
    expect(t.spanAt(t.topY - 50, span), isFalse);
  });

  test('the same angle twice reuses the rotated glass', () {
    final t = TiltedLiquid()..tilt(0.3);
    final level = t.levelFor(2);
    t.tilt(0.3);
    expect(t.levelFor(2), level);
  });
}
