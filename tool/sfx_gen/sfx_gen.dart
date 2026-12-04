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

/// Writes [b] normalised to [peak] (fraction of full scale). With [rmsDb]
/// the level is set by loudness instead (RMS in dBFS, full scale = 1.0) and
/// [peak] becomes a ceiling the result never exceeds.
void _write(String path, Buffer b, {double peak = 0.8, double? rmsDb}) {
  var max = 1e-9;
  var sumSq = 0.0;
  for (final v in b.data) {
    if (v.abs() > max) max = v.abs();
    sumSq += v * v;
  }
  var gain = peak / max;
  if (rmsDb != null) {
    final rms = math.sqrt(sumSq / b.length);
    gain = math.min(gain, math.pow(10, rmsDb / 20) / rms);
  }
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

const _barSec = 5.0;

// Chords as semitones from A4, low to high.
const _am = [-12, -5, 0, 3]; // A3 E4 A4 C5
const _f = [-16, -9, -4, 0]; // F3 C4 F4 A4
const _c = [-21, -14, -9, -5]; // C3 G3 C4 E4
const _g = [-14, -7, -2, 2]; // G3 D4 G4 B4
const _dm = [-19, -12, -7, -4]; // D3 A3 D4 F4

/// 40 s calm loop: Am F C G | F C Dm G as slow pads with a soft plucked
/// arpeggio that changes pattern in the second half. G leads back to Am, so
/// the restart sounds like a resolution, not a jump.
///
/// Seamless by construction: the length is a whole number of samples, every
/// note that rings past the end wraps to the start (the end flows into the
/// start exactly as bar 8 would flow into bar 1), and every note fades to
/// zero inside its window, so nothing is cut off mid-wave.
Buffer musicLoop() {
  const progression = [_am, _f, _c, _g, _f, _c, _dm, _g];
  final b = Buffer(progression.length * _barSec);
  for (var bar = 0; bar < progression.length; bar++) {
    final chord = progression[bar];
    final start = bar * _barSec;
    const padLen = _barSec + 2.2;
    for (final n in chord) {
      final f = _hz(n);
      b.add(start, padLen, (t) {
        return _padEnv(t, padLen) *
            0.18 *
            (math.sin(_tau * f * t) +
                0.4 * math.sin(_tau * f * 2.003 * t) +
                0.15 * math.sin(_tau * f * 0.5 * t));
      }, wrap: true);
    }
    // Eight plucks per bar: rising in the first half, then up-and-down an
    // octave higher and softer, so 40 s does not feel like 4 x 10 s.
    final secondHalf = bar >= progression.length ~/ 2;
    const upDown = [0, 1, 2, 3, 2, 1, 2, 3];
    for (var i = 0; i < 8; i++) {
      final idx = secondHalf ? upDown[i] : i % chord.length;
      final n = chord[idx] + (secondHalf ? 24 : 12);
      final amp = secondHalf ? 0.12 : 0.20;
      const len = 2.4;
      b.add(
        start + i * (_barSec / 8),
        len,
        (t) => amp * _bell(t, _hz(n), decay: 3.6) * _tail(t, len),
        wrap: true,
      );
    }
  }
  return b;
}

/// Fades the last 50 ms of a note window to zero so the cut never clicks.
double _tail(double t, double len) {
  const fade = 0.05;
  final left = len - t;
  return left >= fade ? 1 : (left / fade).clamp(0.0, 1.0);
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
  // About -18 dBFS RMS, with peaks held under -3 dBFS (0.70 < 0.708).
  _write(
    'assets/audio/music/calm_loop.wav',
    musicLoop(),
    peak: 0.70,
    rmsDb: -18,
  );
}
