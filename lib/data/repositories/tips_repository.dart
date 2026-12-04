import 'package:shared_preferences/shared_preferences.dart';

/// One-time tips the player has already seen (tutorial hints, first hint,
/// first extra bottle, daily unlock), so each shows once per install.
abstract interface class TipsRepository {
  bool seen(String tipId);
  Future<void> markSeen(String tipId);
}

class PrefsTipsRepository implements TipsRepository {
  PrefsTipsRepository(this._prefs);

  static const _prefix = 'tip_seen_';

  final SharedPreferences _prefs;

  @override
  bool seen(String tipId) => _prefs.getBool('$_prefix$tipId') ?? false;

  @override
  Future<void> markSeen(String tipId) async {
    await _prefs.setBool('$_prefix$tipId', true);
  }
}

/// In-memory repository for tests.
class FakeTipsRepository implements TipsRepository {
  final Set<String> seenIds = {};

  @override
  bool seen(String tipId) => seenIds.contains(tipId);

  @override
  Future<void> markSeen(String tipId) async => seenIds.add(tipId);
}
