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

double _deltaE(List<double> a, List<double> b) => math.sqrt(
  math.pow(a[0] - b[0], 2) +
      math.pow(a[1] - b[1], 2) +
      math.pow(a[2] - b[2], 2),
);

void main() {
  const liquid = TintPalette.liquid;
  final lab = [for (final c in liquid) _lab(c)];

  test('12 colours, one symbol name each, all unique', () {
    expect(liquid, hasLength(12));
    expect(liquid.toSet(), hasLength(12));
    expect(TintPalette.symbols, hasLength(liquid.length));
    expect(TintPalette.symbols.toSet(), hasLength(liquid.length));
  });

  test('every pair is at least 25 CIE76 deltaE apart', () {
    for (var i = 0; i < liquid.length; i++) {
      for (var j = i + 1; j < liquid.length; j++) {
        expect(
          _deltaE(lab[i], lab[j]),
          greaterThanOrEqualTo(25),
          reason: 'colours $i and $j are too close',
        );
      }
    }
  });

  // Same-family neighbours must also differ in lightness, so they separate
  // without hue (colour-blind players, dim screens).
  const pairs = {
    'red/amber': (0, 1),
    'sky/blue': (5, 6),
    'green/teal': (3, 4),
    'blue/violet': (6, 7),
  };
  for (final MapEntry(key: name, value: (a, b)) in pairs.entries) {
    test('$name differ in hue and lightness', () {
      expect((lab[a][0] - lab[b][0]).abs(), greaterThanOrEqualTo(18));
      expect(_deltaE(lab[a], lab[b]), greaterThanOrEqualTo(25));
    });
  }

  test('the three named pairs are far apart', () {
    expect(_deltaE(lab[0], lab[1]), greaterThanOrEqualTo(55));
    expect(_deltaE(lab[5], lab[6]), greaterThanOrEqualTo(55));
    expect(_deltaE(lab[3], lab[4]), greaterThanOrEqualTo(55));
  });
}
