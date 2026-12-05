import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/core/constants/palette.dart';
import 'package:tint_tangle/features/game/flame/render/colour_symbols.dart';
import 'package:tint_tangle/features/game/flame/render/liquid_layer.dart';
import 'package:tint_tangle/features/game/flame/render/symbol_renderer.dart';

/// Which points of a 9x9 grid over the symbol box fall inside [p].
String _signature(Path p) {
  const r = ColourSymbols.radius;
  final b = StringBuffer();
  for (var y = 0; y < 9; y++) {
    for (var x = 0; x < 9; x++) {
      final o = Offset(-r + x * r / 4, -r + y * r / 4);
      b.write(p.contains(o) ? '#' : '.');
    }
  }
  return b.toString();
}

void main() {
  test('one symbol per palette colour', () {
    expect(ColourSymbols.count, TintPalette.liquid.length);
  });

  test('symbols are cached', () {
    for (var i = 0; i < ColourSymbols.count; i++) {
      expect(identical(ColourSymbols.forId(i), ColourSymbols.forId(i)), isTrue);
    }
    // Ids past the palette wrap like board colours do.
    expect(identical(ColourSymbols.forId(12), ColourSymbols.forId(0)), isTrue);
  });

  test('every colour id has a different shape', () {
    final shapes = {
      for (var i = 0; i < ColourSymbols.count; i++)
        _signature(ColourSymbols.forId(i)),
    };
    expect(shapes, hasLength(ColourSymbols.count));
  });

  test('symbols fit the layer band', () {
    for (var i = 0; i < ColourSymbols.count; i++) {
      final bounds = ColourSymbols.forId(i).getBounds();
      expect(bounds.width, lessThanOrEqualTo(ColourSymbols.radius * 2.4));
      expect(bounds.height, lessThanOrEqualTo(ColourSymbols.radius * 2.4));
      expect(bounds.width, greaterThan(ColourSymbols.radius));
    }
  });

  test('palette colours map back to their id', () {
    for (var i = 0; i < TintPalette.liquid.length; i++) {
      expect(ColourSymbols.idOf(TintPalette.liquid[i]), i);
    }
    expect(ColourSymbols.idOf(const Color(0xFF000001)), isNull);
  });

  group('SymbolRenderer', () {
    void paint(
      SymbolRenderer r,
      List<LiquidLayer> layers, {
      double rot = 0,
      bool coveredOnly = false,
    }) {
      final recorder = PictureRecorder();
      r.paint(
        Canvas(recorder),
        layers,
        counterRotation: rot,
        coveredOnly: coveredOnly,
      );
      recorder.endRecording().dispose();
    }

    test('one symbol per whole layer, merged runs included', () {
      final r = SymbolRenderer();
      paint(
        r,
        LiquidLayer.fromColors([
          TintPalette.liquid[0],
          TintPalette.liquid[0],
          TintPalette.liquid[3],
        ]),
      );
      expect(r.lastDrawn, 3);
    });

    test('thin pouring bands are skipped, tilted bottles still draw', () {
      final r = SymbolRenderer();
      paint(r, [
        LiquidLayer(TintPalette.liquid[1], 1),
        LiquidLayer(TintPalette.liquid[2], 0.1),
      ], rot: 0.6);
      expect(r.lastDrawn, 1);
      paint(r, const []);
      expect(r.lastDrawn, 0);
    });

    test('covered layers get a question mark, even without colour-blind', () {
      final r = SymbolRenderer();
      final layers = LiquidLayer.fromColors([
        TintPalette.mystery,
        TintPalette.mystery,
        TintPalette.liquid[2],
      ]);
      paint(r, layers, coveredOnly: true);
      expect(r.lastDrawn, 2);
      paint(r, layers);
      expect(r.lastDrawn, 3);
    });
  });

  test('the question mark differs from every colour symbol', () {
    final q = _signature(ColourSymbols.question);
    for (var i = 0; i < ColourSymbols.count; i++) {
      expect(_signature(ColourSymbols.forId(i)), isNot(q));
    }
    expect(ColourSymbols.idOf(TintPalette.mystery), isNull);
  });
}
