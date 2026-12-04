import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tint_tangle/data/repositories/tips_repository.dart';

void main() {
  test('a tip is unseen until marked, and stays seen', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = PrefsTipsRepository(prefs);
    expect(repo.seen('first_hint'), isFalse);
    await repo.markSeen('first_hint');
    expect(PrefsTipsRepository(prefs).seen('first_hint'), isTrue);
    expect(repo.seen('first_bottle'), isFalse);
  });
}
