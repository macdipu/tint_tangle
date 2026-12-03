import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';

void main() {
  test('sound starts on and the choice is saved', () async {
    final repo = FakeSettingsRepository();
    final cubit = SettingsCubit(repo);
    expect(cubit.state, isTrue);

    await cubit.setSound(on: false);
    expect(cubit.state, isFalse);
    expect(repo.soundOn, isFalse);

    expect(SettingsCubit(repo).state, isFalse);
  });
}
