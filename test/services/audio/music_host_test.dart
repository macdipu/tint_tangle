import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/services/audio/music_host.dart';
import 'package:tint_tangle/services/audio/music_service.dart';

void main() {
  late FakeMusicService music;
  late SettingsCubit settings;

  Future<void> pumpHost(WidgetTester tester, {bool musicOn = true}) async {
    final repo = FakeSettingsRepository();
    await repo.saveMusicOn(value: musicOn);
    settings = SettingsCubit(repo);
    addTearDown(settings.close);
    await tester.pumpWidget(
      BlocProvider.value(
        value: settings,
        child: MusicHost(service: music, child: const SizedBox()),
      ),
    );
  }

  setUp(() => music = FakeMusicService());

  testWidgets('starts at low volume when music is on', (tester) async {
    await pumpHost(tester);
    expect(music.playback, MusicPlayback.playing);
    expect(music.calls, ['volume', 'start']);
    expect(music.volume, defaultMusicVolume);
  });

  testWidgets('does not start when music is off at launch', (tester) async {
    await pumpHost(tester, musicOn: false);
    expect(music.playback, MusicPlayback.stopped);
    expect(music.calls, isNot(contains('start')));
  });

  testWidgets('follows the music toggle live', (tester) async {
    await pumpHost(tester);
    await settings.setMusic(on: false);
    await tester.pump();
    expect(music.playback, MusicPlayback.stopped);

    await settings.setMusic(on: true);
    await tester.pump();
    expect(music.playback, MusicPlayback.playing);
    expect(music.calls, ['volume', 'start', 'stop', 'start']);
  });

  testWidgets('pauses in the background and resumes on return', (tester) async {
    await pumpHost(tester);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
      expect(music.playback, MusicPlayback.paused, reason: '$state');
    }
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(music.playback, MusicPlayback.playing);
    expect(music.calls, ['volume', 'start', 'pause', 'resume']);
  });

  testWidgets('turned off while in the background stays off on return', (
    tester,
  ) async {
    await pumpHost(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await settings.setMusic(on: false);
    await tester.pump();
    expect(music.playback, MusicPlayback.stopped);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(music.playback, MusicPlayback.stopped);
  });

  testWidgets('turned on while in the background waits for return', (
    tester,
  ) async {
    await pumpHost(tester, musicOn: false);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await settings.setMusic(on: true);
    await tester.pump();
    expect(music.playback, MusicPlayback.stopped);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(music.playback, MusicPlayback.playing);
  });

  testWidgets('stops when removed, without disposing an injected service', (
    tester,
  ) async {
    await pumpHost(tester);
    await tester.pumpWidget(const SizedBox());
    expect(music.playback, MusicPlayback.stopped);
    expect(music.disposed, isFalse);
  });

  testWidgets('the real service never throws without an audio plugin', (
    tester,
  ) async {
    // Real platform and asset futures never finish under fake time.
    await tester.runAsync(() async {
      final real = FlameMusicService(
        callTimeout: const Duration(milliseconds: 100),
      );
      await real.setVolume(0.2);
      await real.start();
      expect(real.playback, MusicPlayback.playing);
      await real.pause();
      expect(real.playback, MusicPlayback.paused);
      await real.resume();
      await real.stop();
      expect(real.playback, MusicPlayback.stopped);
      await real.dispose();
    });
    // Only the missing test plugin may complain, through the framework's
    // error reporter; nothing escapes the service itself.
    final error = tester.takeException();
    expect(error, anyOf(isNull, isA<MissingPluginException>()));
  });
}
