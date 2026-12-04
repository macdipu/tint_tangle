import 'package:shared_preferences/shared_preferences.dart';
import 'package:tint_tangle/data/persistence/blob_store.dart';

/// Player settings that survive restarts.
abstract interface class SettingsRepository {
  bool get soundOn;
  Future<void> saveSoundOn({required bool value});

  bool get vibrationOn;
  Future<void> saveVibrationOn({required bool value});

  bool get reduceMotion;
  Future<void> saveReduceMotion({required bool value});

  bool get musicOn;
  Future<void> saveMusicOn({required bool value});

  bool get colourBlind;
  Future<void> saveColourBlind({required bool value});

  /// Daily reminders; off until the player opts in.
  bool get remindersOn;
  Future<void> saveRemindersOn({required bool value});
}

class PrefsSettingsRepository implements SettingsRepository {
  PrefsSettingsRepository(this._store)
    : _values = {..._defaults, ...?_store.read(spec)};

  final BlobStore _store;
  final Map<String, Object?> _values;

  static const _defaults = <String, bool>{
    'sound': true,
    'vibration': true,
    'reduceMotion': false,
    'music': true,
    'colourBlind': false,
    'reminders': false,
  };

  /// Blob field name to old prefs key, for the one-time import.
  static const _legacy = {
    'sound': 'sound_on',
    'vibration': 'vibration_on',
    'reduceMotion': 'reduce_motion',
    'music': 'music_on',
    'colourBlind': 'colour_blind',
  };

  /// Settings stay on this device; they are not part of cloud save.
  static const spec = BlobSpec(
    key: 'settings',
    version: 1,
    importLegacy: _importLegacy,
  );

  static Map<String, Object?>? _importLegacy(SharedPreferences prefs) {
    if (!_legacy.values.any(prefs.containsKey)) return null;
    return {
      for (final e in _legacy.entries)
        e.key: prefs.getBool(e.value) ?? _defaults[e.key],
    };
  }

  bool _get(String key) =>
      _values[key] is bool ? _values[key]! as bool : _defaults[key]!;

  Future<void> _set(String key, {required bool value}) {
    _values[key] = value;
    return _store.write(spec, {for (final k in _defaults.keys) k: _get(k)});
  }

  @override
  bool get soundOn => _get('sound');

  @override
  Future<void> saveSoundOn({required bool value}) =>
      _set('sound', value: value);

  @override
  bool get vibrationOn => _get('vibration');

  @override
  Future<void> saveVibrationOn({required bool value}) =>
      _set('vibration', value: value);

  @override
  bool get reduceMotion => _get('reduceMotion');

  @override
  Future<void> saveReduceMotion({required bool value}) =>
      _set('reduceMotion', value: value);

  @override
  bool get musicOn => _get('music');

  @override
  Future<void> saveMusicOn({required bool value}) =>
      _set('music', value: value);

  @override
  bool get colourBlind => _get('colourBlind');

  @override
  Future<void> saveColourBlind({required bool value}) =>
      _set('colourBlind', value: value);

  @override
  bool get remindersOn => _get('reminders');

  @override
  Future<void> saveRemindersOn({required bool value}) =>
      _set('reminders', value: value);
}

/// In-memory repository for tests.
class FakeSettingsRepository implements SettingsRepository {
  @override
  bool soundOn = true;

  @override
  bool vibrationOn = true;

  @override
  bool reduceMotion = false;

  @override
  bool musicOn = true;

  @override
  bool colourBlind = false;

  @override
  bool remindersOn = false;

  @override
  Future<void> saveSoundOn({required bool value}) async => soundOn = value;

  @override
  Future<void> saveVibrationOn({required bool value}) async =>
      vibrationOn = value;

  @override
  Future<void> saveReduceMotion({required bool value}) async =>
      reduceMotion = value;

  @override
  Future<void> saveMusicOn({required bool value}) async => musicOn = value;

  @override
  Future<void> saveColourBlind({required bool value}) async =>
      colourBlind = value;

  @override
  Future<void> saveRemindersOn({required bool value}) async =>
      remindersOn = value;
}
