import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// Structural checks for the synthesized audio in assets/audio.
///
/// These cannot judge how a sound feels, only that every file is a valid,
/// non-silent, non-clipping WAV and that the music loops without a click.
class _Wav {
  new(this.sampleRate, this.samples);

  factory read(File file) {
    final bytes = file.readAsBytesSync();
    final d = ByteData.sublistView(bytes);
    String tag(int off) => String.fromCharCodes(bytes.sublist(off, off + 4));
    expect(tag(0), 'RIFF', reason: file.path);
    expect(tag(8), 'WAVE', reason: file.path);
    expect(tag(36), 'data', reason: file.path);
    expect(d.getUint16(20, Endian.little), 1, reason: 'PCM');
    expect(d.getUint16(22, Endian.little), 1, reason: 'mono');
    expect(d.getUint16(34, Endian.little), 16, reason: '16-bit');
    final len = d.getUint32(40, Endian.little);
    expect(len, bytes.length - 44, reason: 'data size in header');
    final samples = Int16List.sublistView(bytes, 44, 44 + len);
    return _Wav(d.getUint32(24, Endian.little), samples);
  }

  final int sampleRate;
  final Int16List samples;

  double get seconds => samples.length / sampleRate;
  int get peak => samples.fold(0, (m, s) => math.max(m, s.abs()));
  double get rms {
    var sum = 0.0;
    for (final s in samples) {
      sum += s * s;
    }
    return math.sqrt(sum / samples.length);
  }
}

void main() {
  final sfxDir = Directory('assets/audio/sfx');
  final sfx = sfxDir.listSync().whereType<File>().where(
    (f) => f.path.endsWith('.wav'),
  );

  test('all expected sound effects exist', () {
    final names = sfx.map((f) => f.uri.pathSegments.last).toSet();
    expect(
      names,
      containsAll([
        'select.wav',
        'deselect.wav',
        'pour.wav',
        'bubble.wav',
        'invalid.wav',
        'button.wav',
        'coin.wav',
        'star.wav',
        'win.wav',
      ]),
    );
  });

  for (final f in sfx) {
    test('${f.uri.pathSegments.last} is a sane short sound', () {
      final w = _Wav.read(f);
      expect(w.sampleRate, 22050);
      expect(w.seconds, inInclusiveRange(0.05, 3));
      expect(w.peak, greaterThan(8000), reason: 'audible');
      expect(w.peak, lessThan(32767), reason: 'not clipping');
      expect(w.rms, greaterThan(300), reason: 'not near silent');
    });
  }

  test('music loop is long, quiet and seamless', () {
    final w = _Wav.read(File('assets/audio/music/calm_loop.wav'));
    expect(w.seconds, inInclusiveRange(30, 60));
    expect(w.samples.lengthInBytes, lessThan(2500000), reason: 'small APK');
    // Peaks under -3 dBFS, RMS about -18 dBFS (full scale 32767).
    expect(w.peak, lessThan(23197), reason: 'music sits below effects');
    expect(w.rms, inInclusiveRange(3680, 4630), reason: '-18 dBFS +- 1 dB');
    // Wrap-around notes mean the last and first samples join smoothly.
    final jump = (w.samples.last - w.samples.first).abs();
    expect(jump, lessThan(1500), reason: 'loop seam must not click');
    final typicalStep = () {
      var total = 0;
      for (var i = 1; i < 2000; i++) {
        total += (w.samples[i] - w.samples[i - 1]).abs();
      }
      return total / 1999;
    }();
    expect(jump, lessThan(typicalStep * 6 + 50));
  });
}
