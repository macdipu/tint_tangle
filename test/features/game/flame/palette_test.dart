import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/core/constants/palette.dart';

/// sRGB (D65) to CIELAB.
List<double> _lab(Color c) {
  double lin(double v) =>
      v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  final r = lin(c.r);
  final g = lin(c.g);
  final b = lin(c.b);
  final x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047;
  final y = 0.2126 * r + 0.7152 * g + 0.0722 * b;
  final z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883;
  double f(double t) =>
      t > 0.008856 ? math.pow(t, 1 / 3).toDouble() : 7.787 * t + 16 / 116;
  return [116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z))];
}

double _rad(double deg) => deg * math.pi / 180;

/// CIEDE2000: the colour difference that best matches what people see.
double _deltaE(List<double> x, List<double> y) {
  final [l1, a1, b1] = x;
  final [l2, a2, b2] = y;
  final c1 = math.sqrt(a1 * a1 + b1 * b1);
  final c2 = math.sqrt(a2 * a2 + b2 * b2);
  final cMean7 = math.pow((c1 + c2) / 2, 7);
  final g = 0.5 * (1 - math.sqrt(cMean7 / (cMean7 + math.pow(25, 7))));
  final a1p = (1 + g) * a1;
  final a2p = (1 + g) * a2;
  final c1p = math.sqrt(a1p * a1p + b1 * b1);
  final c2p = math.sqrt(a2p * a2p + b2 * b2);
  double hue(double b, double a) {
    final h = math.atan2(b, a) * 180 / math.pi;
    return h < 0 ? h + 360 : h;
  }

  final h1 = hue(b1, a1p);
  final h2 = hue(b2, a2p);
  var dh = h2 - h1;
  if (dh > 180) dh -= 360;
  if (dh < -180) dh += 360;
  final dL = l2 - l1;
  final dC = c2p - c1p;
  final dH = 2 * math.sqrt(c1p * c2p) * math.sin(_rad(dh / 2));
  final lMean = (l1 + l2) / 2;
  final cpMean = (c1p + c2p) / 2;
  var hMean = (h1 + h2) / 2;
  if ((h1 - h2).abs() > 180) hMean += 180;
  final t =
      1 -
      0.17 * math.cos(_rad(hMean - 30)) +
      0.24 * math.cos(_rad(2 * hMean)) +
      0.32 * math.cos(_rad(3 * hMean + 6)) -
      0.20 * math.cos(_rad(4 * hMean - 63));
  final lDev = math.pow(lMean - 50, 2);
  final sl = 1 + 0.015 * lDev / math.sqrt(20 + lDev);
  final sc = 1 + 0.045 * cpMean;
  final sh = 1 + 0.015 * cpMean * t;
  final cp7 = math.pow(cpMean, 7);
  final rt =
      -2 *
      math.sqrt(cp7 / (cp7 + math.pow(25, 7))) *
      math.sin(_rad(60 * math.exp(-math.pow((hMean - 275) / 25, 2))));
  return math.sqrt(
    math.pow(dL / sl, 2) +
        math.pow(dC / sc, 2) +
        math.pow(dH / sh, 2) +
        rt * (dC / sc) * (dH / sh),
  );
}

void main() {
  const liquid = TintPalette.liquid;
  final lab = [for (final c in liquid) _lab(c)];

  /// Smallest difference among the first [count] colours.
  double prefixMin(int count) {
    var min = double.infinity;
    for (var i = 0; i < count; i++) {
      for (var j = i + 1; j < count; j++) {
        min = math.min(min, _deltaE(lab[i], lab[j]));
      }
    }
    return min;
  }

  test('CIEDE2000 matches a published reference pair', () {
    // Sharma et al. (2005) test data, pair 1.
    expect(
      _deltaE([50, 2.6772, -79.7751], [50, 0, -82.7485]),
      closeTo(2.0425, 0.001),
    );
  });

  test('12 colours, one symbol name each, all unique', () {
    expect(liquid, hasLength(12));
    expect(liquid.toSet(), hasLength(12));
    expect(TintPalette.symbols, hasLength(liquid.length));
    expect(TintPalette.symbols.toSet(), hasLength(liquid.length));
  });

  test('every pair is at least 28 CIEDE2000 apart', () {
    for (var i = 0; i < liquid.length; i++) {
      for (var j = i + 1; j < liquid.length; j++) {
        expect(
          _deltaE(lab[i], lab[j]),
          greaterThanOrEqualTo(28),
          reason: 'colours $i and $j are too close',
        );
      }
    }
  });

  // Levels use colour ids 0..n-1: early levels must get the clearest set.
  test('early levels get the most different colours', () {
    expect(prefixMin(2), greaterThanOrEqualTo(55)); // levels 1-3
    expect(prefixMin(3), greaterThanOrEqualTo(45));
    expect(prefixMin(4), greaterThanOrEqualTo(30));
    expect(prefixMin(6), greaterThanOrEqualTo(29.5));
  });

  // Same-family neighbours must also differ in lightness, so they separate
  // without hue (colour-blind players, dim screens).
  const pairs = {
    'red/amber': (0, 11),
    'sky/blue': (5, 2),
    'green/teal': (3, 8),
    'blue/violet': (2, 7),
  };
  for (final MapEntry(key: name, value: (a, b)) in pairs.entries) {
    test('$name differ in lightness too', () {
      expect((lab[a][0] - lab[b][0]).abs(), greaterThanOrEqualTo(18));
    });
  }
}
