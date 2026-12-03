/// Small deterministic random generator (mulberry32).
///
/// `dart:math` Random(seed) is not guaranteed identical across platforms.
/// Levels must be the same on every device and in the offline level tool, so
/// this uses plain 32-bit arithmetic that behaves the same on VM and web.
class SeededRng {
  SeededRng(int seed) : _state = seed & _mask32;

  static const _mask32 = 0xFFFFFFFF;

  int _state;

  /// Next 32-bit unsigned value.
  int nextUint32() {
    _state = (_state + 0x6D2B79F5) & _mask32;
    var t = _state;
    t = _imul(t ^ (t >> 15), t | 1);
    t = (t ^ ((t + _imul(t ^ (t >> 7), t | 61)) & _mask32)) & _mask32;
    return (t ^ (t >> 14)) & _mask32;
  }

  /// Integer in `[0, max)`.
  int nextInt(int max) {
    assert(max > 0, 'max must be positive');
    return nextUint32() % max;
  }

  /// Double in `[0, 1)`.
  double nextDouble() => nextUint32() / 4294967296;

  /// In-place Fisher-Yates shuffle.
  void shuffle<T>(List<T> items) {
    for (var i = items.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final tmp = items[i];
      items[i] = items[j];
      items[j] = tmp;
    }
  }

  /// 32-bit integer multiply that never exceeds 53 bits (web safe).
  static int _imul(int a, int b) {
    final ah = (a >> 16) & 0xFFFF;
    final al = a & 0xFFFF;
    final bh = (b >> 16) & 0xFFFF;
    final bl = b & 0xFFFF;
    return ((al * bl) + ((((ah * bl) + (al * bh)) << 16) & _mask32)) & _mask32;
  }
}
