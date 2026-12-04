import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/services/updates/update_service.dart';

void main() {
  test('nothing new: nothing to do', () {
    expect(UpdatePolicy.decide(UpdateCheck.none), UpdateAction.none);
  });

  test('a normal update downloads in the background', () {
    const c = UpdateCheck(
      available: true,
      priority: 2,
      flexibleAllowed: true,
      immediateAllowed: true,
    );
    expect(UpdatePolicy.decide(c), UpdateAction.flexible);
  });

  test('only a critical update takes over the screen', () {
    const c = UpdateCheck(
      available: true,
      priority: 4,
      flexibleAllowed: true,
      immediateAllowed: true,
    );
    expect(UpdatePolicy.decide(c), UpdateAction.immediate);
  });

  test('critical but immediate not allowed: falls back to flexible', () {
    const c = UpdateCheck(available: true, priority: 5, flexibleAllowed: true);
    expect(UpdatePolicy.decide(c), UpdateAction.flexible);
  });

  test('a finished download offers the restart first', () {
    const c = UpdateCheck(available: true, downloaded: true);
    expect(UpdatePolicy.decide(c), UpdateAction.install);
  });

  test('available but no flow allowed: nothing', () {
    const c = UpdateCheck(available: true);
    expect(UpdatePolicy.decide(c), UpdateAction.none);
  });
}
