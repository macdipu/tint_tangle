// Generates the Game UI kit art for the controls group (GameTabs signs).
// Run: flutter test tool/asset_gen/kit_controls_gen_test.dart
//
// Deterministic: same code produces the same files. Never edit generated
// files by hand; change the painters and rerun.
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/ui_kit/controls/tab_sign_geometry.dart';

import 'art_kit.dart';
import 'painters/kit_controls_painters.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('kit controls: tab sign', () async {
    await writePng(
      TabSignGeometry.asset,
      design: TabSignGeometry.designSize,
      out: TabSignGeometry.designSize * TabSignGeometry.exportScale,
      paint: paintTabSign,
    );
  });
}
