// Generates the Game UI kit button and tag art into assets/images/kit/.
// Run: flutter test tool/asset_gen/kit_buttons_gen_test.dart
//
// Deterministic: same code produces the same files. Never edit generated
// files by hand; change the painters and rerun.
import 'package:flutter_test/flutter_test.dart';

import 'art_kit.dart';
import 'painters/button_painters.dart';
import 'painters/kit_buttons_painters.dart';

const _kit = 'assets/images/kit';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('kit wide buttons', () async {
    for (final e in kitWideButtons.entries) {
      await writePng(
        '$_kit/${e.key}.png',
        design: buttonDesignSize,
        paint: e.value,
      );
    }
  });

  test('kit padlock and ad play disc', () async {
    await writePng(
      '$_kit/padlock.png',
      design: kitIconDesignSize,
      paint: paintPadlock,
    );
    await writePng(
      '$_kit/ad_play.png',
      design: kitIconDesignSize,
      paint: paintAdPlay,
    );
  });
}
