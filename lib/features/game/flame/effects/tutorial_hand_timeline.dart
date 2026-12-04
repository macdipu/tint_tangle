import 'dart:math' as math;

/// One frame of the tutorial hand: where it is between the two bottles,
/// how visible it is and how far it is pressed.
class HandPose {
  /// 0 over the source bottle, 1 over the target bottle.
  double travel = 0;

  /// 0 hidden to 1 fully shown.
  double opacity = 0;

  /// 0 lifted to 1 fully pressed (a tap).
  double press = 0;

  // Mutable and reused so the per-frame update allocates nothing.
  void _set(double travel, double opacity, double press) {
    this.travel = travel;
    this.opacity = opacity;
    this.press = press;
  }
}

/// Looping choreography of the tutorial hand. Pure math, no Flame, so the
/// timing is easy to test and tune.
///
/// Full loop: fade in over the source, tap, glide to the target, tap, fade
/// out, pause. With `targetOnly` (source already picked up) the hand just
/// taps the target. With `reduceMotion` the hand does not glide: it fades
/// out over the source and back in over the target, and taps once each.
abstract final class TutorialHandTimeline {
  static const fadeIn = 0.25;
  static const tap = 0.55;
  static const glide = 0.6;
  static const fadeOut = 0.3;
  static const pause = 0.5;

  /// Loop length in seconds.
  static double cycle({required bool targetOnly, required bool reduceMotion}) {
    if (targetOnly) return fadeIn + tap + fadeOut + pause;
    final move = reduceMotion ? fadeOut + fadeIn : glide;
    return fadeIn + tap + move + tap + fadeOut + pause;
  }

  static double _ease(double x) => x * x * (3 - 2 * x);

  static double _unit(double x) => x.clamp(0.0, 1.0);

  /// One tap over [tap] seconds; reduced motion presses less deep.
  static double _press(double t, {required bool reduceMotion}) {
    final p = math.sin(math.pi * _unit(t / tap));
    return reduceMotion ? 0.6 * p : p;
  }

  /// Pose at [time] seconds into the loop.
  static HandPose at(
    double time, {
    bool targetOnly = false,
    bool reduceMotion = false,
  }) {
    final pose = HandPose();
    write(time, pose, targetOnly: targetOnly, reduceMotion: reduceMotion);
    return pose;
  }

  /// Writes the pose at [time] into [out].
  static void write(
    double time,
    HandPose out, {
    bool targetOnly = false,
    bool reduceMotion = false,
  }) {
    final len = cycle(targetOnly: targetOnly, reduceMotion: reduceMotion);
    var t = time % len;
    final start = targetOnly ? 1.0 : 0.0;

    // Fade in over the first bottle.
    if (t < fadeIn) {
      out._set(start, _ease(t / fadeIn), 0);
      return;
    }
    t -= fadeIn;
    // Tap it.
    if (t < tap) {
      out._set(start, 1, _press(t, reduceMotion: reduceMotion));
      return;
    }
    t -= tap;
    if (!targetOnly) {
      if (reduceMotion) {
        // Cross-fade between bottles instead of sliding.
        if (t < fadeOut) {
          out._set(0, 1 - _ease(t / fadeOut), 0);
          return;
        }
        t -= fadeOut;
        if (t < fadeIn) {
          out._set(1, _ease(t / fadeIn), 0);
          return;
        }
        t -= fadeIn;
      } else {
        if (t < glide) {
          out._set(_ease(t / glide), 1, 0);
          return;
        }
        t -= glide;
      }
      if (t < tap) {
        out._set(1, 1, _press(t, reduceMotion: reduceMotion));
        return;
      }
      t -= tap;
    }
    // Fade out, then rest hidden until the loop restarts.
    if (t < fadeOut) {
      out._set(1, 1 - _ease(t / fadeOut), 0);
      return;
    }
    out._set(1, 0, 0);
  }
}
