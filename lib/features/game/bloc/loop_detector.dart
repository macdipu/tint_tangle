/// Notices when the player is going in circles: the same position (by its
/// canonical key, so bottle order does not matter) reached [repeatLimit]
/// times, or [staleLimit] pours in a row that reach no new position.
///
/// Counts one attempt only; [reset] starts over (restart, extra bottle, or
/// after the player has been told).
class LoopDetector {
  LoopDetector(
    String start, {
    this.repeatLimit = defaultRepeatLimit,
    this.staleLimit = defaultStaleLimit,
  }) {
    reset(start);
  }

  static const defaultRepeatLimit = 3;
  static const defaultStaleLimit = 12;

  final int repeatLimit;
  final int staleLimit;

  final Map<String, int> _visits = {};
  int _stale = 0;

  /// Records a pour that reached [key]. True when this pour shows the
  /// player is looping.
  bool visit(String key) {
    final count = (_visits[key] ?? 0) + 1;
    _visits[key] = count;
    _stale = count == 1 ? 0 : _stale + 1;
    return count >= repeatLimit || _stale >= staleLimit;
  }

  /// An undo takes the player back off [key]: trying a pour and undoing it
  /// is exploring, not looping, so that visit does not count.
  void leave(String key) {
    final count = _visits[key];
    if (count == null) return;
    if (count <= 1) {
      _visits.remove(key);
    } else {
      _visits[key] = count - 1;
    }
    if (_stale > 0) _stale--;
  }

  /// Forgets everything; [start] counts as seen once.
  void reset(String start) {
    _visits
      ..clear()
      ..[start] = 1;
    _stale = 0;
  }
}
