import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:tint_tangle/features/game/flame/render/bottle_geometry.dart';

typedef _G = BottleGeometry;

/// Where liquid sits in a tilted bottle: each layer boundary is the level
/// that holds the same amount as when upright, so liquid runs toward the
/// neck as the bottle tips instead of keeping its upright height.
///
/// Works in the counter-rotated frame the renderers draw in (bottle design
/// space turned so "down" is the screen's down, pivoting on the column's
/// centre). Areas come from the inside of the glass as a polygon; levels
/// are found by bisection. Buffers are allocated once, so a frame
/// allocates nothing.
class TiltedLiquid {
  TiltedLiquid() {
    final n = _upright.length ~/ 2;
    _rotated = Float64List(n * 2);
    // Clipping a polygon against a line adds at most one point per edge.
    _clipped = Float64List((n * 2 + 4) * 2);
  }

  /// Pivot of the counter-rotation (same as the renderers').
  static const double pivotX = (_G.liquidLeft + _G.liquidRight) / 2;
  static const double pivotY = (_G.liquidTop + _G.liquidBottom) / 2;

  /// Inside of the glass where liquid can be: the liquid column, rounded at
  /// the base, narrowing through the shoulders into the neck.
  static final Path insidePath = _insidePath();

  static final Float64List _upright = _flatten(insidePath, 5);
  static final double _uprightTotal = _area(_upright, _upright.length ~/ 2);

  late final Float64List _rotated;
  late final Float64List _clipped;
  int _n = 0;
  double _angle = double.nan;
  double _minY = 0;
  double _maxY = 0;

  /// Lowest and highest level in the tilted frame.
  double get bottomY => _maxY;
  double get topY => _minY;

  /// Prepares for drawing at [counterRotation] (radians, as passed to the
  /// renderers). Cheap when the angle has not changed.
  void tilt(double counterRotation) {
    if (counterRotation == _angle) return;
    _angle = counterRotation;
    // Points drawn at q show at T(c) R(a) T(-c) q in the bottle; the glass
    // therefore sits at T(c) R(-a) T(-c) p in the drawing frame.
    final cos = math.cos(-counterRotation);
    final sin = math.sin(-counterRotation);
    _n = _upright.length ~/ 2;
    _minY = double.infinity;
    _maxY = -double.infinity;
    for (var i = 0; i < _n; i++) {
      final x = _upright[2 * i] - pivotX;
      final y = _upright[2 * i + 1] - pivotY;
      final ry = x * sin + y * cos + pivotY;
      _rotated[2 * i] = x * cos - y * sin + pivotX;
      _rotated[2 * i + 1] = ry;
      if (ry < _minY) _minY = ry;
      if (ry > _maxY) _maxY = ry;
    }
  }

  /// Level (y in the tilted frame) under which [units] layers of liquid
  /// fit, measured like the upright column ([_G.layerHeight] per unit).
  double levelFor(double units) {
    if (units <= 0) return _maxY;
    final target = math.min(
      _uprightAreaBelow(_G.liquidBottom - units * _G.layerHeight),
      _uprightTotal,
    );
    var lo = _minY;
    var hi = _maxY;
    for (var i = 0; i < 28; i++) {
      final mid = (lo + hi) / 2;
      if (_areaBelow(_rotated, _n, mid) > target) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return (lo + hi) / 2;
  }

  /// Left and right edge of the inside of the glass along the level [y],
  /// written into [out] as (left, right); false when [y] misses it.
  bool spanAt(double y, List<double> out) {
    var left = double.infinity;
    var right = -double.infinity;
    for (var i = 0; i < _n; i++) {
      final j = (i + 1) % _n;
      final y0 = _rotated[2 * i + 1];
      final y1 = _rotated[2 * j + 1];
      if ((y0 <= y) == (y1 <= y)) continue;
      final x0 = _rotated[2 * i];
      final x1 = _rotated[2 * j];
      final x = x0 + (x1 - x0) * (y - y0) / (y1 - y0);
      if (x < left) left = x;
      if (x > right) right = x;
    }
    if (left > right) return false;
    out[0] = left;
    out[1] = right;
    return true;
  }

  double _uprightAreaBelow(double y) =>
      _areaBelowStatic(_upright, _upright.length ~/ 2, y, _clipped);

  double _areaBelow(Float64List poly, int n, double y) =>
      _areaBelowStatic(poly, n, y, _clipped);

  /// Area of the polygon part with y >= [level] (below it on screen):
  /// Sutherland-Hodgman against one horizontal line, then the shoelace.
  static double _areaBelowStatic(
    Float64List poly,
    int n,
    double level,
    Float64List out,
  ) {
    var m = 0;
    for (var i = 0; i < n; i++) {
      final j = (i + 1) % n;
      final x0 = poly[2 * i];
      final y0 = poly[2 * i + 1];
      final x1 = poly[2 * j];
      final y1 = poly[2 * j + 1];
      final in0 = y0 >= level;
      final in1 = y1 >= level;
      if (in0) {
        out[2 * m] = x0;
        out[2 * m + 1] = y0;
        m++;
      }
      if (in0 != in1) {
        out[2 * m] = x0 + (x1 - x0) * (level - y0) / (y1 - y0);
        out[2 * m + 1] = level;
        m++;
      }
    }
    return m < 3 ? 0 : _area(out, m);
  }

  static double _area(Float64List p, int n) {
    var sum = 0.0;
    for (var i = 0; i < n; i++) {
      final j = (i + 1) % n;
      sum += p[2 * i] * p[2 * j + 1] - p[2 * j] * p[2 * i + 1];
    }
    return sum.abs() / 2;
  }

  static Float64List _flatten(Path path, double step) {
    final points = <double>[];
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += step) {
        final p = metric.getTangentForOffset(d)!.position;
        points
          ..add(p.dx)
          ..add(p.dy);
      }
    }
    return Float64List.fromList(points);
  }

  static Path _insidePath() {
    const inset = _G.liquidLeft - _G.bodyLeft;
    const left = _G.liquidLeft;
    const right = _G.liquidRight;
    const bottom = _G.liquidBottom + _G.surfaceRadiusY;
    const r = _G.cornerRadius - inset;
    const neckL = _G.neckLeft + 8;
    const neckR = _G.neckRight - 8;
    const top = _G.neckTop + 6;
    return Path()
      ..moveTo(neckL, top)
      ..lineTo(neckL, _G.shoulderStart)
      ..cubicTo(
        neckL,
        _G.shoulderStart + 52,
        left,
        _G.shoulderEnd - 56,
        left,
        _G.shoulderEnd,
      )
      ..lineTo(left, bottom - r)
      ..quadraticBezierTo(left, bottom, left + r, bottom)
      ..lineTo(right - r, bottom)
      ..quadraticBezierTo(right, bottom, right, bottom - r)
      ..lineTo(right, _G.shoulderEnd)
      ..cubicTo(
        right,
        _G.shoulderEnd - 56,
        neckR,
        _G.shoulderStart + 52,
        neckR,
        _G.shoulderStart,
      )
      ..lineTo(neckR, top)
      ..close();
  }
}
