// Generates the Game UI kit surface art (panels, ribbon, close button, toast
// icons). Run: flutter test tool/asset_gen/kit_surfaces_gen_test.dart
//
// Deterministic: same code produces the same files. Never edit generated
// files by hand; change the painters and rerun.
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/ui_kit/surfaces/surface_art.dart';

import 'art_kit.dart';
import 'painters/kit_surfaces_painters.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('kit surfaces', () async {
    for (final e in surfaceArt.entries) {
      await writePng(
        e.key,
        design: e.value.$1,
        out: surfaceArtLogicalSize(e.key) * SurfaceArt.pixelRatio,
        paint: e.value.$2,
      );
    }
  });
}
