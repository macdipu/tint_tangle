import 'package:shared_preferences/shared_preferences.dart';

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
}

class PrefsSettingsRepository implements SettingsRepository {
  PrefsSettingsRepository(this._prefs);

  static const _soundKey = 'sound_on';
  static const _vibrationKey = 'vibration_on';
  static const _reduceMotionKey = 'reduce_motion';
  static const _musicKey = 'music_on';
  static const _colourBlindKey = 'colour_blind';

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

  @override
  bool get reduceMotion => _prefs.getBool(_reduceMotionKey) ?? false;

  @override
  Future<void> saveReduceMotion({required bool value}) async {
    await _prefs.setBool(_reduceMotionKey, value);
  }

  @override
  bool get musicOn => _prefs.getBool(_musicKey) ?? true;

  @override
  Future<void> saveMusicOn({required bool value}) async {
    await _prefs.setBool(_musicKey, value);
  }

  @override
  bool get colourBlind => _prefs.getBool(_colourBlindKey) ?? false;

  @override
  Future<void> saveColourBlind({required bool value}) async {
    await _prefs.setBool(_colourBlindKey, value);
  }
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
}
