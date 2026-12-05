import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:tint_tangle/services/audio/sfx_voice_bank.dart';

/// Sound effects in assets/audio/sfx.
enum Sfx {
  select('sfx/select.wav'),
  deselect('sfx/deselect.wav'),
  pour('sfx/pour.wav'),
  bubble('sfx/bubble.wav'),
  invalid('sfx/invalid.wav'),
  button('sfx/button.wav'),
  coin('sfx/coin.wav'),
  star('sfx/star.wav'),
  win('sfx/win.wav');

  Sfx(this.file);

  /// Path relative to assets/audio/.
  final String file;
}

/// Plays sound effects. Abstract so tests and muted mode need no audio.
abstract interface class AudioService {
  Future<void> init();
  void play(Sfx sfx);
  bool get enabled;
  set enabled(bool value);
}

/// Real implementation on top of a shared [SfxVoiceBank].
///
/// Cheap to create: every instance plays through the same fixed set of
/// players; only [enabled] is its own.
class FlameAudioService implements AudioService {
  FlameAudioService({SfxVoiceBank? bank}) : _bank = bank ?? SfxVoiceBank.shared;

  final SfxVoiceBank _bank;

  @override
  bool enabled = true;

  @override
  Future<void> init() async {
    try {
      await FlameAudio.audioCache.loadAll([for (final s in Sfx.values) s.file]);
    } on Object catch (e) {
      // Missing audio must never stop the game from starting.
      debugPrint('Audio preload failed: $e');
    }
    await _bank.init();
  }

  @override
  void play(Sfx sfx) {
    if (!enabled) return;
    _bank.play(sfx);
  }
}

/// Silent implementation for tests.
class NoopAudioService implements AudioService {
  final played = <Sfx>[];

  @override
  bool enabled = true;

  @override
  Future<void> init() async {}

  @override
  void play(Sfx sfx) => played.add(sfx);
}
