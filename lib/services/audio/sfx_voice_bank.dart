import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';

/// One reusable player for one sound effect.
abstract interface class SfxVoice {
  /// Plays the clip from the start, cutting this voice's previous run.
  Future<void> replay();
}

/// Makes one voice for [sfx].
typedef SfxVoiceFactory = Future<SfxVoice> Function(Sfx sfx);

/// A fixed set of players per sound effect, created once and reused.
///
/// `FlameAudio.play` creates a new native player for every call and never
/// frees it in low-latency mode (no completion event). Every tap, pour and
/// coin leaked one, and after a few levels the hundreds left alive made the
/// whole game stutter. Here each effect owns [voicesPer] players that take
/// turns, so the player count never grows.
class SfxVoiceBank {
  SfxVoiceBank({SfxVoiceFactory? createVoice, this.voicesPer = _voicesPer})
    : _createVoice = createVoice ?? _AudioPlayerVoice.create;

  /// The bank every real [FlameAudioService] shares, so pages that make
  /// their own service never add players either.
  static final SfxVoiceBank shared = SfxVoiceBank();

  /// Overlapping runs of one effect. Coins land in bursts, so they get more.
  static int _voicesPer(Sfx sfx) => switch (sfx) {
    Sfx.coin || Sfx.bubble => 4,
    _ => 3,
  };

  final SfxVoiceFactory _createVoice;
  final int Function(Sfx sfx) voicesPer;
  final Map<Sfx, List<SfxVoice>> _voices = {};
  final Map<Sfx, int> _next = {};
  Future<void>? _ready;

  /// Number of voices made so far, for tests and diagnostics.
  int get voiceCount => _voices.values.fold(0, (n, v) => n + v.length);

  /// Creates every voice once; later calls return the same future.
  Future<void> init() => _ready ??= _build();

  Future<void> _build() async {
    for (final sfx in Sfx.values) {
      final voices = <SfxVoice>[];
      for (var i = 0; i < voicesPer(sfx); i++) {
        try {
          voices.add(await _createVoice(sfx));
        } on Object catch (e) {
          // A broken clip must never stop the game from starting.
          debugPrint('Audio voice failed for ${sfx.file}: $e');
          break;
        }
      }
      _voices[sfx] = voices;
    }
  }

  /// Plays [sfx] on its next voice. Silent until [init] has finished; the
  /// first call starts it, so menus need no explicit preload.
  void play(Sfx sfx) {
    if (_ready == null) unawaited(init());
    final voices = _voices[sfx];
    if (voices == null || voices.isEmpty) return;
    final i = _next[sfx] ?? 0;
    _next[sfx] = (i + 1) % voices.length;
    unawaited(_safeReplay(voices[i], sfx));
  }

  Future<void> _safeReplay(SfxVoice voice, Sfx sfx) async {
    try {
      await voice.replay();
    } on Object catch (e) {
      debugPrint('Audio play failed for ${sfx.file}: $e');
    }
  }
}

class _AudioPlayerVoice implements SfxVoice {
  _AudioPlayerVoice(this._player);

  final AudioPlayer _player;

  // Same context as FlameAudio.play: never pause the player's own music.
  static final AudioContext _context = AudioContextConfig(
    focus: AudioContextConfigFocus.mixWithOthers,
  ).build();

  static Future<SfxVoice> create(Sfx sfx) async {
    final player = AudioPlayer()
      ..audioCache = FlameAudio.audioCache
      // No position polling: low-latency clips never report completion, so
      // the default per-frame updater would call the platform every frame
      // for as long as the app runs, once per player.
      ..positionUpdater = null;
    await player.setAudioContext(_context);
    await player.setPlayerMode(PlayerMode.lowLatency);
    // stop, not release: the clip stays loaded for the next replay.
    await player.setReleaseMode(ReleaseMode.stop);
    await player.setSource(AssetSource(sfx.file));
    return _AudioPlayerVoice(player);
  }

  @override
  Future<void> replay() async {
    await _player.stop();
    await _player.resume();
  }
}
