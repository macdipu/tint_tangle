import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:tint_tangle/features/game/attempt/level_attempt.dart';

/// The one half-played level the player can resume. Only the latest is
/// kept: starting another level and leaving it replaces it.
abstract interface class AttemptRepository {
  /// The saved attempt for [slot], or null when there is none or the saved
  /// one belongs to another puzzle.
  LevelAttempt? load(String slot);
  Future<void> save(LevelAttempt attempt);

  /// Forgets the attempt for [slot] (won, or restarted from scratch).
  Future<void> clear(String slot);
}

class PrefsAttemptRepository implements AttemptRepository {
  PrefsAttemptRepository(this._prefs);

  static const _key = 'level_attempt';

  final SharedPreferences _prefs;

  LevelAttempt? _read() {
    final raw = _prefs.getString(_key);
    if (raw == null) return null;
    try {
      return LevelAttempt.fromJson(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }

  @override
  LevelAttempt? load(String slot) {
    final attempt = _read();
    return attempt?.slot == slot ? attempt : null;
  }

  @override
  Future<void> save(LevelAttempt attempt) async {
    await _prefs.setString(_key, jsonEncode(attempt.toJson()));
  }

  @override
  Future<void> clear(String slot) async {
    // Leave another level's save alone.
    if (_read() case final a? when a.slot != slot) return;
    await _prefs.remove(_key);
  }
}

/// In-memory repository for tests.
class FakeAttemptRepository implements AttemptRepository {
  LevelAttempt? saved;
  int saves = 0;

  @override
  LevelAttempt? load(String slot) => saved?.slot == slot ? saved : null;

  @override
  Future<void> save(LevelAttempt attempt) async {
    saved = attempt;
    saves++;
  }

  @override
  Future<void> clear(String slot) async {
    if (saved?.slot == slot) saved = null;
  }
}
