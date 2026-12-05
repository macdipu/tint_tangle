import 'dart:async';

import 'package:flame_audio/bgm.dart';
import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';

/// The background music loop in assets/audio (made by tool/sfx_gen).
const calmLoop = 'music/calm_loop.wav';

/// Music sits well under the sound effects.
const defaultMusicVolume = 0.35;

/// What the music player is doing.
enum MusicPlayback { stopped, playing, paused }

/// Plays one looping music track. Abstract so tests need no audio plugin.
///
/// No method ever throws: music failing must never break the game.
abstract interface class MusicService {
  MusicPlayback get playback;

  /// Starts the loop from the top; does nothing if already playing.
  Future<void> start();

  /// Stops and rewinds.
  Future<void> stop();

  /// Pauses where it is, keeping the position for [resume].
  Future<void> pause();

  /// Continues after [pause]; does nothing unless paused.
  Future<void> resume();

  /// Sets the volume, 0 to 1.
  Future<void> setVolume(double volume);

  /// Frees the player.
  Future<void> dispose();
}

/// Real implementation on top of flame_audio's [Bgm] looping player.
class FlameMusicService implements MusicService {
  FlameMusicService({
    this.track = calmLoop,
    this._volume = defaultMusicVolume,
    this.callTimeout = const Duration(seconds: 5),
  });

  final String track;

  /// Longest wait for one platform call before it is given up on.
  final Duration callTimeout;
  double _volume;
  Bgm? _bgm;

  @override
  MusicPlayback playback = MusicPlayback.stopped;

  // Lifecycle pause/resume is driven by MusicHost, so Bgm.initialize (which
  // adds its own observer) is not used; only its audio context is copied, so
  // the player's own music apps are not interrupted.
  Bgm? _player() {
    if (_bgm != null) return _bgm;
    // Creating an AudioPlayer starts an async platform call whose failure
    // (no plugin in tests, broken audio service) would surface as an
    // uncaught error; the zone turns it into a log line.
    runZonedGuarded(() {
      final bgm = Bgm(audioCache: FlameAudio.audioCache);
      // A loop never completes, so the default per-frame position updater
      // would call the platform on every frame while music plays.
      bgm.audioPlayer.positionUpdater = null;
      _bgm = bgm;
      unawaited(
        _guard(
          'context',
          () => bgm.audioPlayer.setAudioContext(
            AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
                .build(),
          ),
        ),
      );
    }, (e, _) => debugPrint('Music player failed: $e'));
    return _bgm;
  }

  @override
  Future<void> start() async {
    if (playback == MusicPlayback.playing) return;
    playback = MusicPlayback.playing;
    final bgm = _player();
    if (bgm == null) return;
    await _guard('start', () => bgm.play(track, volume: _volume));
  }

  @override
  Future<void> stop() async {
    if (playback == MusicPlayback.stopped) return;
    playback = MusicPlayback.stopped;
    final bgm = _bgm;
    if (bgm == null) return;
    await _guard('stop', bgm.stop);
  }

  @override
  Future<void> pause() async {
    if (playback != MusicPlayback.playing) return;
    playback = MusicPlayback.paused;
    final bgm = _bgm;
    if (bgm == null) return;
    await _guard('pause', bgm.pause);
  }

  @override
  Future<void> resume() async {
    if (playback != MusicPlayback.paused) return;
    playback = MusicPlayback.playing;
    final bgm = _bgm;
    if (bgm == null) return;
    await _guard('resume', bgm.resume);
  }

  @override
  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.0, 1.0);
    final bgm = _bgm;
    if (bgm == null) return;
    await _guard('volume', () => bgm.audioPlayer.setVolume(_volume));
  }

  @override
  Future<void> dispose() async {
    playback = MusicPlayback.stopped;
    final bgm = _bgm;
    _bgm = null;
    if (bgm == null) return;
    await _guard('dispose', bgm.dispose);
  }

  // Calls run one after another, so a pause sent while play is still
  // loading cannot be overtaken by that play finishing later.
  Future<void> _queue = Future<void>.value();

  Future<void> _guard(String what, Future<void> Function() action) {
    return _queue = _queue.then((_) async {
      try {
        // Calls run one after another, so a platform call that never
        // answers must not hold up every later one.
        await action().timeout(callTimeout);
      } on Object catch (e) {
        debugPrint('Music $what failed: $e');
      }
    });
  }
}

/// Silent implementation for tests: records every call.
class FakeMusicService implements MusicService {
  final calls = <String>[];
  double volume = defaultMusicVolume;
  bool disposed = false;

  @override
  MusicPlayback playback = MusicPlayback.stopped;

  @override
  Future<void> start() async {
    if (playback == MusicPlayback.playing) return;
    calls.add('start');
    playback = MusicPlayback.playing;
  }

  @override
  Future<void> stop() async {
    if (playback == MusicPlayback.stopped) return;
    calls.add('stop');
    playback = MusicPlayback.stopped;
  }

  @override
  Future<void> pause() async {
    if (playback != MusicPlayback.playing) return;
    calls.add('pause');
    playback = MusicPlayback.paused;
  }

  @override
  Future<void> resume() async {
    if (playback != MusicPlayback.paused) return;
    calls.add('resume');
    playback = MusicPlayback.playing;
  }

  @override
  Future<void> setVolume(double volume) async {
    calls.add('volume');
    this.volume = volume;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    playback = MusicPlayback.stopped;
  }
}
