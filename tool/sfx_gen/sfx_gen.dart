// Synthesizes every sound effect and the music loop as 16-bit mono WAV.
// Run: bash scripts/dart.sh run tool/sfx_gen/sfx_gen.dart
//
// Self-contained and deterministic (own tiny noise generator, no samples).
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const sampleRate = 22050;
const _tau = 2 * math.pi;

/// Deterministic white noise in [-1, 1).
class _Noise {
  _Noise(this._s);
  int _s;

  double next() {
    _s = (_s * 1664525 + 1013904223) & 0xFFFFFFFF;
    return _s / 2147483648 - 1;
  }
}

/// A mono sample buffer with helpers to mix tones into it.
class Buffer {
  Buffer(double seconds) : data = Float64List((seconds * sampleRate).round());

  final Float64List data;
  int get length => data.length;

  /// Adds [fn(t)] starting at [start] seconds for [duration] seconds.
  void add(
    double start,
    double duration,
    double Function(double t) fn, {
    bool wrap = false,
  }) {
    final from = (start * sampleRate).round();
    final count = (duration * sampleRate).round();
    for (var i = 0; i < count; i++) {
      var idx = from + i;
      if (idx >= length) {
        if (!wrap) break;
        idx %= length;
      }
      data[idx] += fn(i / sampleRate);
    }
  }
}

double _expDecay(double t, double rate) => math.exp(-t * rate);

/// Soft attack so tones never click.
double _attack(double t, [double a = 0.004]) => t >= a ? 1 : t / a;

/// Bell-like tone: a few harmonics with faster-decaying overtones.
double _bell(double t, double freq, {double decay = 6}) {
  return (math.sin(_tau * freq * t) * _expDecay(t, decay) +
          0.35 * math.sin(_tau * freq * 2.01 * t) * _expDecay(t, decay * 1.8) +
          0.15 * math.sin(_tau * freq * 3.02 * t) * _expDecay(t, decay * 2.6)) *
      _attack(t);
}

/// Frequency sweep from [f0] to [f1] over [dur], phase-accumulated.
double Function(double) _chirp(double f0, double f1, double dur, double decay) {
  var phase = 0.0;
  var last = 0.0;
  return (t) {
    final k = (t / dur).clamp(0.0, 1.0);
    final f = f0 + (f1 - f0) * k;
    phase += _tau * f * (t - last);
    last = t;
    return math.sin(phase) * _expDecay(t, decay) * _attack(t, 0.003);
  };
}

void _write(String path, Buffer b, {double peak = 0.8}) {
  var max = 1e-9;
  for (final v in b.data) {
    if (v.abs() > max) max = v.abs();
  }
  final gain = peak / max;
  final pcm = Int16List(b.length);
  for (var i = 0; i < b.length; i++) {
    pcm[i] = (b.data[i] * gain * 32767).round().clamp(-32768, 32767);
  }
  final bytes = BytesBuilder();
  final header = ByteData(44);
  void ascii(int off, String s) {
    for (var i = 0; i < s.length; i++) {
      header.setUint8(off + i, s.codeUnitAt(i));
    }
  }

  final dataLen = pcm.lengthInBytes;
  ascii(0, 'RIFF');
  header.setUint32(4, 36 + dataLen, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little); // PCM
  header.setUint16(22, 1, Endian.little); // mono
  header.setUint32(24, sampleRate, Endian.little);
  header.setUint32(28, sampleRate * 2, Endian.little);
  header.setUint16(32, 2, Endian.little);
  header.setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  header.setUint32(40, dataLen, Endian.little);
  bytes
    ..add(header.buffer.asUint8List())
    ..add(pcm.buffer.asUint8List());
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes.toBytes());
  stdout.writeln(
    '${path.padRight(40)} ${(b.length / sampleRate).toStringAsFixed(2)}s '
    '${(44 + dataLen) ~/ 1024} KB',
  );
}

double _hz(int semitonesFromA4) =>
    440 * math.pow(2, semitonesFromA4 / 12).toDouble();

// ---------------------------------------------------------------- effects

Buffer select() {
  final b = Buffer(0.14)..add(0, 0.14, _chirp(520, 820, 0.08, 18));
  return b;
}

Buffer deselect() {
  return Buffer(0.12)..add(0, 0.12, _chirp(680, 440, 0.08, 20));
}

/// Liquid pour: filtered noise swell plus random bubbles.
Buffer pour() {
  const dur = 0.9;
  final b = Buffer(dur + 0.1);
  final noise = _Noise(7);
  var lp = 0.0;
  b.add(0, dur, (t) {
    // Low-pass opens as the stream thickens, then closes.
    final k = math.sin(math.pi * (t / dur).clamp(0, 1));
    final alphaLp = 0.06 + 0.22 * k;
    lp += alphaLp * (noise.next() - lp);
    final env = math.pow(k, 0.6) * 0.9;
    return lp * env * 2.2;
  });
  final rng = _Noise(99);
  for (var i = 0; i < 26; i++) {
    final at = 0.05 + (rng.next() * 0.5 + 0.5) * (dur - 0.15);
    final f0 = 380 + (rng.next() * 0.5 + 0.5) * 500;
    final amp = 0.10 + (rng.next() * 0.5 + 0.5) * 0.14;
    final c = _chirp(f0, f0 * 1.9, 0.05, 38);
    b.add(at, 0.09, (t) => c(t) * amp);
  }
  return b;
}

Buffer bubblePop() {
  return Buffer(0.12)..add(0, 0.12, _chirp(320, 980, 0.06, 32));
}

Buffer invalid() {
  final b = Buffer(0.22);
  b.add(0, 0.22, (t) {
    final f = 190 - 60 * (t / 0.22);
    return (math.sin(_tau * f * t) + 0.4 * math.sin(_tau * f * 2 * t)) *
        _expDecay(t, 14) *
        _attack(t, 0.006);
  });
  return b;
}

Buffer button() {
  return Buffer(0.07)..add(0, 0.07, _chirp(900, 700, 0.05, 55));
}

Buffer coin() {
  final b = Buffer(0.5);
  b
    ..add(0, 0.4, (t) => _bell(t, _hz(14), decay: 9)) // B5
    ..add(0.07, 0.4, (t) => _bell(t, _hz(19), decay: 7)); // E6
  return b;
}

Buffer star() {
  final b = Buffer(0.8);
  for (var i = 0; i < 3; i++) {
    b.add(i * 0.09, 0.6, (t) => _bell(t, _hz(12 + i * 4), decay: 5));
  }
  return b;
}

Buffer win() {
  final b = Buffer(2.0);
  const notes = [3, 7, 10, 15, 19]; // C5 E5 G5 C6 E6
  for (var i = 0; i < notes.length; i++) {
    b.add(i * 0.13, 1.5, (t) => _bell(t, _hz(notes[i]), decay: 3.2));
  }
  final noise = _Noise(5);
  b.add(0.5, 1.2, (t) => noise.next() * 0.04 * _expDecay(t, 4));
  return b;
}

// ----------------------------------------------------------------- music

/// 24 s calm loop: Am - F - C - G pads with a soft plucked arpeggio.
/// Notes that ring past the end wrap to the start so the loop is seamless.
Buffer musicLoop() {
  const bars = 4;
  const barSec = 6.0;
  final b = Buffer(bars * barSec);
  // Chords as semitones from A4.
  const chords = [
    [-12, -5, 0, 3], // Am: A3 E4 A4 C5
    [-16, -9, -4, 0], // F: F3 C4 F4 A4 (approx)
    [-21, -9, -5, -2], // C: C3-ish voicing
    [-19, -7, -3, 2], // G
  ];
  for (var c = 0; c < bars; c++) {
    final start = c * barSec;
    for (final n in chords[c]) {
      final f = _hz(n);
      b.add(start, barSec + 2.2, (t) {
        final env = _padEnv(t, barSec + 2.2);
        return env *
            0.18 *
            (math.sin(_tau * f * t) +
                0.4 * math.sin(_tau * f * 2.003 * t) +
                0.15 * math.sin(_tau * f * 0.5 * t));
      }, wrap: true);
    }
    // Gentle arpeggio plucks, eight per bar.
    for (var i = 0; i < 8; i++) {
      final n = chords[c][i % chords[c].length] + 12;
      b.add(
        start + i * (barSec / 8),
        1.4,
        (t) => 0.20 * _bell(t, _hz(n), decay: 3.6),
        wrap: true,
      );
    }
  }
  return b;
}

double _padEnv(double t, double len) {
  const attack = 1.6;
  const release = 2.4;
  if (t < attack) return t / attack;
  if (t > len - release) return ((len - t) / release).clamp(0.0, 1.0);
  return 1;
}

void main() {
  const sfx = 'assets/audio/sfx';
  _write('$sfx/select.wav', select());
  _write('$sfx/deselect.wav', deselect());
  _write('$sfx/pour.wav', pour());
  _write('$sfx/bubble.wav', bubblePop());
  _write('$sfx/invalid.wav', invalid());
  _write('$sfx/button.wav', button());
  _write('$sfx/coin.wav', coin());
  _write('$sfx/star.wav', star());
  _write('$sfx/win.wav', win());
  _write('assets/audio/music/calm_loop.wav', musicLoop(), peak: 0.5);
}
