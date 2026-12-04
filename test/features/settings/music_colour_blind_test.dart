import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tint_tangle/data/persistence/blob_store.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';

void main() {
  test('music defaults on, colour-blind defaults off; both change', () async {
    final repo = FakeSettingsRepository();
    final cubit = SettingsCubit(repo);
    expect(cubit.state.musicOn, isTrue);
    expect(cubit.state.colourBlind, isFalse);
    await cubit.setMusic(on: false);
    await cubit.setColourBlind(on: true);
    expect(cubit.state.musicOn, isFalse);
    expect(cubit.state.colourBlind, isTrue);
    expect(repo.musicOn, isFalse);
    expect(repo.colourBlind, isTrue);
    await cubit.close();
  });

  test('both survive a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final cubit = SettingsCubit(PrefsSettingsRepository(BlobStore(prefs)));
    await cubit.setMusic(on: false);
    await cubit.setColourBlind(on: true);
    final again = SettingsCubit(PrefsSettingsRepository(BlobStore(prefs)))
        .state;
    expect(again.musicOn, isFalse);
    expect(again.colourBlind, isTrue);
  });
}
