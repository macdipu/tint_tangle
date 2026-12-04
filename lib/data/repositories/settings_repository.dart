import 'package:shared_preferences/shared_preferences.dart';

/// Player settings that survive restarts.
abstract interface class SettingsRepository {
  bool get soundOn;
  Future<void> saveSoundOn({required bool value});

  bool get vibrationOn;
  Future<void> saveVibrationOn({required bool value});
}

class PrefsSettingsRepository implements SettingsRepository {
  PrefsSettingsRepository(this._prefs);

  static const _soundKey = 'sound_on';
  static const _vibrationKey = 'vibration_on';

  final SharedPreferences _prefs;

  @override
  bool get soundOn => _prefs.getBool(_soundKey) ?? true;

  @override
  Future<void> saveSoundOn({required bool value}) async {
    await _prefs.setBool(_soundKey, value);
  }

  @override
  bool get vibrationOn => _prefs.getBool(_vibrationKey) ?? true;

  @override
  Future<void> saveVibrationOn({required bool value}) async {
    await _prefs.setBool(_vibrationKey, value);
  }
}

/// In-memory repository for tests.
class FakeSettingsRepository implements SettingsRepository {
  @override
  bool soundOn = true;

  @override
  bool vibrationOn = true;

  @override
  Future<void> saveSoundOn({required bool value}) async => soundOn = value;

  @override
  Future<void> saveVibrationOn({required bool value}) async =>
      vibrationOn = value;
}
