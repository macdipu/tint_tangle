import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Turns a blob of version N into version N+1. Pure, so each step is unit
/// tested on its own.
typedef BlobMigration = Map<String, Object?> Function(Map<String, Object?>);

/// One persisted domain (economy, progress, daily, settings) saved as one
/// versioned JSON blob under [key] (ADR-0003, D8/D14).
class BlobSpec {
  const BlobSpec({
    required this.key,
    required this.version,
    this.migrations = const {},
    this.importLegacy,
  });

  final String key;

  /// The schemaVersion this build writes.
  final int version;

  /// `migrations[n]` upgrades a version-n blob to n+1.
  final Map<int, BlobMigration> migrations;

  /// Builds a current-version blob from the pre-blob prefs keys, for players
  /// updating from a build before blobs existed. Null when there is nothing
  /// to import (a fresh install).
  final Map<String, Object?>? Function(SharedPreferences prefs)? importLegacy;

  String get prevKey => '${key}_prev';
}

/// Why a read did not use the main copy, for analytics.
enum BlobRecovery { usedPrevious, unreadable }

/// Reads and writes [BlobSpec] blobs in shared preferences.
///
/// Every write bumps `seq` and stamps `schemaVersion` and `deviceId`, so a
/// later cloud merge can tell which side is newer. The last good copy is
/// kept under `<key>_prev`: a corrupt blob falls back to it, never silently
/// to zero (design §6.1).
class BlobStore {
  BlobStore(this._prefs, {Random? random, this.onRecovery})
    : _random = random ?? Random.secure();

  static const deviceIdKey = 'device_id';

  final SharedPreferences _prefs;
  final Random _random;

  /// Told when a blob could not be read from its main copy.
  final void Function(String key, BlobRecovery how)? onRecovery;

  /// Random id made on first launch; identifies this install in merges.
  String get deviceId {
    final existing = _prefs.getString(deviceIdKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final id = [for (var i = 0; i < 16; i++) _random.nextInt(256)]
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    // Fire and forget: shared_preferences caches the value at once.
    _prefs.setString(deviceIdKey, id).ignore();
    return id;
  }

  /// The blob at its current version, or null when there is none yet and
  /// nothing to import. Migrations run in memory; the upgraded blob is saved
  /// on the next write.
  Map<String, Object?>? read(BlobSpec spec) {
    final main = _decode(spec, _prefs.getString(spec.key));
    if (main != null) return main;
    final hadMain = _prefs.containsKey(spec.key);
    final prev = _decode(spec, _prefs.getString(spec.prevKey));
    if (prev != null) {
      if (hadMain) onRecovery?.call(spec.key, BlobRecovery.usedPrevious);
      return prev;
    }
    if (hadMain) {
      onRecovery?.call(spec.key, BlobRecovery.unreadable);
      return null;
    }
    return spec.importLegacy?.call(_prefs);
  }

  /// Saves [data] as the new main copy; the old main copy becomes `_prev`.
  Future<void> write(BlobSpec spec, Map<String, Object?> data) async {
    final current = _prefs.getString(spec.key);
    final lastSeq = _seqOf(current) ?? _seqOf(_prefs.getString(spec.prevKey));
    final blob = {
      ...data,
      'schemaVersion': spec.version,
      'seq': (lastSeq ?? 0) + 1,
      'deviceId': deviceId,
    };
    if (current != null && _decode(spec, current) != null) {
      await _prefs.setString(spec.prevKey, current);
    }
    await _prefs.setString(spec.key, jsonEncode(blob));
  }

  Map<String, Object?>? _decode(BlobSpec spec, String? text) {
    if (text == null) return null;
    try {
      final json = jsonDecode(text);
      if (json is! Map<String, Object?>) return null;
      var blob = json;
      final stored = blob['schemaVersion'];
      if (stored is! int || stored < 1 || stored > spec.version) {
        // A blob from a newer app build cannot be understood safely.
        return null;
      }
      var version = stored;
      while (version != spec.version) {
        final step = spec.migrations[version];
        if (step == null) return null;
        blob = {...step(blob), 'schemaVersion': version + 1};
        version = version + 1;
      }
      return blob;
    } on Object {
      return null;
    }
  }

  int? _seqOf(String? text) {
    if (text == null) return null;
    try {
      final json = jsonDecode(text);
      return json is Map && json['seq'] is int ? json['seq'] as int : null;
    } on Object {
      return null;
    }
  }
}
