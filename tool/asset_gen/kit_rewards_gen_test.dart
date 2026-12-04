// Generates the rewards kit art. Run:
//   flutter test tool/asset_gen/kit_rewards_gen_test.dart
//
// Deterministic: same code produces the same files. Never edit generated
// files by hand; change the painters and rerun.
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/ui_kit/rewards/loader_flask_geometry.dart';

import 'art_kit.dart';
import 'painters/kit_rewards_painters.dart';

const _kit = 'assets/images/kit';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('rewards kit art', () async {
    await writePng(
      '$_kit/icon_flame.png',
      design: kitFlameDesignSize,
      paint: paintKitFlame,
    );
    // Shown at about 96 dp wide: 1.5x the design keeps it sharp at 3x.
    final flaskOut = LoaderFlaskGeometry.designSize * 1.5;
    await writePng(
      '$_kit/loader_flask_back.png',
      design: LoaderFlaskGeometry.designSize,
      out: Size(flaskOut.width, flaskOut.height),
      paint: paintKitLoaderFlaskBack,
    );
    await writePng(
      '$_kit/loader_flask_front.png',
      design: LoaderFlaskGeometry.designSize,
      out: Size(flaskOut.width, flaskOut.height),
      paint: paintKitLoaderFlaskFront,
    );
  });
}
