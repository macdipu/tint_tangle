import 'dart:math' as math;

/// Timing of one pour: approach and tilt, liquid flow, then retreat.
///
/// Pure math (no Flame) so the choreography is easy to test and tune.
class PourTimeline {
  const PourTimeline(this.t);

  static const approachDuration = 0.30;
  static const flowDuration = 0.55;
  static const retreatDuration = 0.30;
  static const double total = approachDuration + flowDuration + retreatDuration;

  /// Maximum tilt of the pouring bottle, in radians (about 50 degrees).
  static const maxTilt = 0.87;

  /// Seconds since the pour started.
  final double t;

  static double _ease(double x) => x * x * (3 - 2 * x);

  static double _unit(double x) => x.clamp(0.0, 1.0);

  /// 0 to 1 while the bottle moves over the target and tilts; stays 1 after.
  double get approach => _ease(_unit(t / approachDuration));

  /// 0 to 1 while liquid moves from source to target (eased).
  double get flow => _ease(_unit((t - approachDuration) / flowDuration));

  /// 0 to 1 while the bottle returns; stays 1 after.
  double get retreat =>
      _ease(_unit((t - approachDuration - flowDuration) / retreatDuration));

  /// Pose blend: 0 at rest, 1 fully tilted over the target.
  double get pose => approach * (1 - retreat);

  /// Stream opacity: fades in as the flow starts and out as it ends.
  double get streamOpacity {
    final f = _unit((t - approachDuration) / flowDuration);
    if (f <= 0 || f >= 1) return 0;
    return math.min(1, math.min(f / 0.12, (1 - f) / 0.12));
  }

  bool get isDone => t >= total;
}
