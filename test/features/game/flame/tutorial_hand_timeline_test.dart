import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/features/game/flame/effects/tutorial_hand_timeline.dart';

void main() {
  test('starts hidden over the source and taps it', () {
    final p0 = TutorialHandTimeline.at(0);
    expect(p0.travel, 0);
    expect(p0.opacity, 0);
    final tap = TutorialHandTimeline.at(
      TutorialHandTimeline.fadeIn + TutorialHandTimeline.tap / 2,
    );
    expect(tap.travel, 0);
    expect(tap.opacity, 1);
    expect(tap.press, closeTo(1, 1e-9));
  });

  test('glides to the target, taps it, then loops', () {
    const atTarget =
        TutorialHandTimeline.fadeIn +
        TutorialHandTimeline.tap +
        TutorialHandTimeline.glide +
        TutorialHandTimeline.tap / 2;
    final p = TutorialHandTimeline.at(atTarget);
    expect(p.travel, 1);
    expect(p.press, closeTo(1, 1e-9));
    final len = TutorialHandTimeline.cycle(
      targetOnly: false,
      reduceMotion: false,
    );
    expect(TutorialHandTimeline.at(len + 0.01).travel, 0);
    expect(TutorialHandTimeline.at(len - 0.01).opacity, 0);
  });

  test('target only stays on the target', () {
    final len = TutorialHandTimeline.cycle(
      targetOnly: true,
      reduceMotion: false,
    );
    for (var t = 0.0; t < len; t += 0.05) {
      expect(TutorialHandTimeline.at(t, targetOnly: true).travel, 1);
    }
  });

  test('reduce motion never glides and presses less', () {
    final len = TutorialHandTimeline.cycle(
      targetOnly: false,
      reduceMotion: true,
    );
    var maxPress = 0.0;
    for (var t = 0.0; t < len; t += 0.01) {
      final p = TutorialHandTimeline.at(t, reduceMotion: true);
      expect(p.travel == 0 || p.travel == 1, isTrue);
      if (p.press > maxPress) maxPress = p.press;
    }
    expect(maxPress, lessThan(0.7));
    expect(maxPress, greaterThan(0));
  });
}
