import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tint_tangle/data/persistence/blob_store.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';

void main() {
  test('reduce motion defaults off and can be turned on', () async {
    final repo = FakeSettingsRepository();
    final cubit = SettingsCubit(repo);
    expect(cubit.state.reduceMotion, isFalse);
    await cubit.setReduceMotion(on: true);
    expect(cubit.state.reduceMotion, isTrue);
    expect(repo.reduceMotion, isTrue);
    await cubit.close();
  });

  test('reduce motion survives a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = PrefsSettingsRepository(BlobStore(prefs));
    expect(repo.reduceMotion, isFalse);
    await SettingsCubit(repo).setReduceMotion(on: true);
    expect(
      SettingsCubit(PrefsSettingsRepository(BlobStore(prefs)))
          .state
          .reduceMotion,
      isTrue,
    );
  });
}
