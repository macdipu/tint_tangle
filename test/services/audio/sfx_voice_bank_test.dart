import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/services/audio/sfx_voice_bank.dart';

class _FakeVoice implements SfxVoice {
  _FakeVoice(this.sfx);

  final Sfx sfx;
  int plays = 0;

  @override
  Future<void> replay() async => plays++;
}

void main() {
  late List<_FakeVoice> made;
  late SfxVoiceBank bank;

  setUp(() {
    made = [];
    bank = SfxVoiceBank(
      createVoice: (sfx) async {
        final v = _FakeVoice(sfx);
        made.add(v);
        return v;
      },
      voicesPer: (_) => 2,
    );
  });

  test('init makes a fixed set of voices once', () async {
    await bank.init();
    await bank.init();
    expect(bank.voiceCount, Sfx.values.length * 2);
  });

  test('many plays never create more voices (leak regression)', () async {
    await bank.init();
    final before = bank.voiceCount;
    for (var i = 0; i < 500; i++) {
      bank.play(Sfx.values[i % Sfx.values.length]);
    }
    await pumpEventQueue();
    expect(bank.voiceCount, before);
    expect(made.fold<int>(0, (n, v) => n + v.plays), 500);
  });

  test('voices of one effect take turns', () async {
    await bank.init();
    bank
      ..play(Sfx.coin)
      ..play(Sfx.coin)
      ..play(Sfx.coin);
    await pumpEventQueue();
    final coins = made.where((v) => v.sfx == Sfx.coin).toList();
    expect(coins.map((v) => v.plays), [2, 1]);
  });

  test('play before init starts init and stays silent', () async {
    bank.play(Sfx.pour);
    await pumpEventQueue();
    expect(bank.voiceCount, Sfx.values.length * 2);
    expect(made.every((v) => v.plays == 0), isTrue);
  });

  test('a failing voice does not stop the rest', () async {
    final bank = SfxVoiceBank(
      createVoice: (sfx) async {
        if (sfx == Sfx.win) throw StateError('no clip');
        return _FakeVoice(sfx);
      },
      voicesPer: (_) => 1,
    );
    await bank.init();
    expect(bank.voiceCount, Sfx.values.length - 1);
    bank.play(Sfx.win); // no voice: silently ignored
  });

  test('disabled service plays nothing', () async {
    await bank.init();
    FlameAudioService(bank: bank)
      ..enabled = false
      ..play(Sfx.pour);
    await pumpEventQueue();
    expect(made.every((v) => v.plays == 0), isTrue);
  });
}
