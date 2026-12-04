import 'package:shared_preferences/shared_preferences.dart';
import 'package:tint_tangle/data/persistence/blob_store.dart';

/// Saved player progress: best stars per level.
abstract interface class ProgressRepository {
  Future<Map<int, int>> loadStars();
  Future<void> saveStars(int level, int stars);
}

class PrefsProgressRepository implements ProgressRepository {
  PrefsProgressRepository(this._store);

  final BlobStore _store;

  /// `{levels: {"1": 3, ...}}`; imported once from the old `stars_v1` list.
  static const spec = BlobSpec(
    key: 'progress',
    version: 1,
    importLegacy: _importLegacy,
  );

  static Map<String, Object?>? _importLegacy(SharedPreferences prefs) {
    final raw = prefs.getStringList('stars_v1');
    if (raw == null) return null;
    final levels = <String, int>{};
    for (final item in raw) {
      final parts = item.split(':');
      if (parts.length != 2) continue;
      final level = int.tryParse(parts[0]);
      final stars = int.tryParse(parts[1]);
      if (level != null && stars != null) levels['$level'] = stars;
    }
    return {'levels': levels};
  }

  @override
  Future<Map<int, int>> loadStars() async {
    final levels = _store.read(spec)?['levels'];
    if (levels is! Map) return {};
    return {
      for (final e in levels.entries)
        if (int.tryParse('${e.key}') case final level?)
          if (e.value case final int stars) level: stars,
    };
  }

  @override
  Future<void> saveStars(int level, int stars) async {
    final current = await loadStars();
    if ((current[level] ?? 0) >= stars) return;
    current[level] = stars;
    await _store.write(spec, {
      'levels': {for (final e in current.entries) '${e.key}': e.value},
    });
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
