import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tint_tangle/data/persistence/blob_store.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';

void main() {
  test('sound starts on and the choice is saved', () async {
    final repo = FakeSettingsRepository();
    final cubit = SettingsCubit(repo);
    expect(cubit.state.soundOn, isTrue);

    await cubit.setSound(on: false);
    expect(cubit.state.soundOn, isFalse);
    expect(repo.soundOn, isFalse);

    expect(SettingsCubit(repo).state.soundOn, isFalse);
  });

  test('vibration starts on and the choice is saved', () async {
    final repo = FakeSettingsRepository();
    final cubit = SettingsCubit(repo);
    expect(cubit.state.vibrationOn, isTrue);

    await cubit.setVibration(on: false);
    expect(cubit.state, const SettingsState(soundOn: true, vibrationOn: false));
    expect(repo.vibrationOn, isFalse);

    expect(SettingsCubit(repo).state.vibrationOn, isFalse);
  });

  test('prefs: vibration defaults on and survives a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = PrefsSettingsRepository(BlobStore(prefs));
    expect(repo.vibrationOn, isTrue);
    expect(repo.soundOn, isTrue);

    await repo.saveVibrationOn(value: false);
    expect(PrefsSettingsRepository(BlobStore(prefs)).vibrationOn, isFalse);
    expect(PrefsSettingsRepository(BlobStore(prefs)).soundOn, isTrue);
  });

  test('prefs: reminders default off and survive a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = PrefsSettingsRepository(BlobStore(prefs));
    expect(repo.remindersOn, isFalse);
    expect(SettingsCubit(repo).state.remindersOn, isFalse);

    await SettingsCubit(repo).setReminders(on: true);
    expect(PrefsSettingsRepository(BlobStore(prefs)).remindersOn, isTrue);
  });
}
