import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/services/haptics/haptics_service.dart';
import 'package:tint_tangle/ui_kit/feedback/game_feedback.dart';
import 'package:tint_tangle/ui_kit/feedback/game_feedback_scope.dart';

void main() {
  late NoopAudioService audio;
  late FakeHapticsService haptics;
  late FakeSettingsRepository repo;
  late SettingsCubit settings;

  setUp(() {
    audio = NoopAudioService();
    haptics = FakeHapticsService();
    repo = FakeSettingsRepository();
    settings = SettingsCubit(repo);
  });

  tearDown(() => settings.close());

  GameFeedback feedback() =>
      GameFeedback.fromSettings(settings, audio: audio, haptics: haptics);

  test('a tap plays one button sfx and one light haptic', () {
    feedback().tap();
    expect(audio.played, [Sfx.button]);
    expect(haptics.lightCount, 1);
  });

  test('sound off keeps the haptic', () async {
    await settings.setSound(on: false);
    feedback().tap();
    expect(audio.played, isEmpty);
    expect(haptics.lightCount, 1);
  });

  test('vibration off keeps the sound', () async {
    await settings.setVibration(on: false);
    feedback().tap();
    expect(audio.played, [Sfx.button]);
    expect(haptics.lightCount, 0);
  });

  test('both off: a tap does nothing', () async {
    await settings.setSound(on: false);
    await settings.setVibration(on: false);
    feedback().tap();
    expect(audio.played, isEmpty);
    expect(haptics.lightCount, 0);
  });

  test('toggles apply to an existing helper without rebuilding it', () async {
    final f = feedback()..tap();
    await settings.setSound(on: false);
    f.tap();
    expect(audio.played, [Sfx.button]);
    expect(haptics.lightCount, 2);
  });

  group('GameFeedbackScope', () {
    testWidgets('returns the feedback it was given', (tester) async {
      final given = feedback();
      late GameFeedback found;
      await tester.pumpWidget(
        GameFeedbackScope(
          feedback: given,
          child: Builder(
            builder: (context) {
              found = GameFeedbackScope.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(found, same(given));
    });

    testWidgets('without a scope falls back to the app settings', (
      tester,
    ) async {
      // Both off, so the fallback's real audio and haptics are never hit.
      await settings.setSound(on: false);
      await settings.setVibration(on: false);
      late GameFeedback found;
      await tester.pumpWidget(
        BlocProvider.value(
          value: settings,
          child: Builder(
            builder: (context) {
              found = GameFeedbackScope.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      expect(found.tap, returnsNormally);
    });
  });
}
