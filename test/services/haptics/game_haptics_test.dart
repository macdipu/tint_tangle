import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/services/haptics/game_haptics.dart';
import 'package:tint_tangle/services/haptics/haptics_service.dart';

void main() {
  test('board events buzz with the right strength', () {
    final fake = FakeHapticsService();
    GameHaptics(fake, () => true)
      ..select()
      ..pour()
      ..star()
      ..bottleDone()
      ..invalid()
      ..win();
    expect(fake.selectionCount, 1);
    expect(fake.lightCount, 2);
    expect(fake.mediumCount, 2);
    expect(fake.heavyCount, 1);
  });

  test('the Vibration setting is read at each event', () {
    final fake = FakeHapticsService();
    var on = false;
    final haptics = GameHaptics(fake, () => on)..win();
    expect(fake.heavyCount, 0);
    on = true;
    haptics.win();
    expect(fake.heavyCount, 1);
  });
}
