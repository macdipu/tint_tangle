import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tint_tangle/data/repositories/attempt_repository.dart';
import 'package:tint_tangle/features/game/attempt/level_attempt.dart';

LevelAttempt attempt(String slot) => LevelAttempt(
  slot: slot,
  initialKey: 'k',
  pours: const [(from: 0, to: 2)],
  undosLeft: 5,
  extraBottlesUsed: 0,
  hintsUsed: 0,
  restarts: 1,
);

void main() {
  Future<PrefsAttemptRepository> repo([
    Map<String, Object> values = const {},
  ]) async {
    SharedPreferences.setMockInitialValues(values);
    return PrefsAttemptRepository(await SharedPreferences.getInstance());
  }

  test('saves and loads only for the same slot', () async {
    final r = await repo();
    await r.save(attempt('level:7'));
    expect(r.load('level:7'), attempt('level:7'));
    expect(r.load('level:8'), isNull);
  });

  test('a newer save replaces the older one', () async {
    final r = await repo();
    await r.save(attempt('level:7'));
    await r.save(attempt('level:8'));
    expect(r.load('level:7'), isNull);
    expect(r.load('level:8'), isNotNull);
  });

  test("clearing one slot leaves another level's save", () async {
    final r = await repo();
    await r.save(attempt('level:7'));
    await r.clear('level:8');
    expect(r.load('level:7'), isNotNull);
    await r.clear('level:7');
    expect(r.load('level:7'), isNull);
  });

  test('a damaged save reads as none', () async {
    final r = await repo({'level_attempt': '{not json'});
    expect(r.load('level:7'), isNull);
  });
}
