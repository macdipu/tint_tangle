// Generates the Game UI kit art used only by the game screen (pause icon).
// Run: flutter test tool/asset_gen/kit_game_gen_test.dart
//
// Deterministic: same code produces the same files. Never edit generated
// files by hand; change the painters and rerun.
import 'package:flutter_test/flutter_test.dart';

import 'art_kit.dart';
import 'painters/kit_game_painters.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('kit game: pause icon', () async {
    await writePng(
      'assets/images/kit/icon_pause.png',
      design: kitGameIconDesignSize,
      paint: paintPauseIcon,
    );
  });
}
