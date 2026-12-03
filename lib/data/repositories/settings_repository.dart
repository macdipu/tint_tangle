import 'package:shared_preferences/shared_preferences.dart';

/// Player settings that survive restarts.
abstract interface class SettingsRepository {
  bool get soundOn;
  Future<void> saveSoundOn({required bool value});
}

class PrefsSettingsRepository implements SettingsRepository {
  PrefsSettingsRepository(this._prefs);

  static const _soundKey = 'sound_on';

  final SharedPreferences _prefs;

  @override
  bool get soundOn => _prefs.getBool(_soundKey) ?? true;

  @override
  Future<void> saveSoundOn({required bool value}) async {
    await _prefs.setBool(_soundKey, value);
  }
}

/// In-memory repository for tests.
class FakeSettingsRepository implements SettingsRepository {
  @override
  bool soundOn = true;

  @override
  Future<void> saveSoundOn({required bool value}) async => soundOn = value;
}
