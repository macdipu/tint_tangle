import 'package:shared_preferences/shared_preferences.dart';

/// Saved player progress: best stars per level.
abstract interface class ProgressRepository {
  Future<Map<int, int>> loadStars();
  Future<void> saveStars(int level, int stars);
}

class PrefsProgressRepository implements ProgressRepository {
  PrefsProgressRepository(this._prefs);

  static const _key = 'stars_v1';

  final SharedPreferences _prefs;

  @override
  Future<Map<int, int>> loadStars() async {
    final raw = _prefs.getStringList(_key) ?? const [];
    final result = <int, int>{};
    for (final item in raw) {
      final parts = item.split(':');
      if (parts.length != 2) continue;
      final level = int.tryParse(parts[0]);
      final stars = int.tryParse(parts[1]);
      if (level != null && stars != null) result[level] = stars;
    }
    return result;
  }

  @override
  Future<void> saveStars(int level, int stars) async {
    final current = await loadStars();
    if ((current[level] ?? 0) >= stars) return;
    current[level] = stars;
    await _prefs.setStringList(_key, [
      for (final e in current.entries) '${e.key}:${e.value}',
    ]);
  }
}

/// In-memory repository for tests.
class FakeProgressRepository implements ProgressRepository {
  final Map<int, int> stars = {};

  @override
  Future<Map<int, int>> loadStars() async => Map.of(stars);

  @override
  Future<void> saveStars(int level, int value) async {
    if ((stars[level] ?? 0) < value) stars[level] = value;
  }
}
