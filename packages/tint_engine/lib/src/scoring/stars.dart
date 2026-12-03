/// Star rating (LEVEL_PLAN section 6.2).
abstract final class Stars {
  /// Stars for a finished level.
  ///
  /// [par] is the solver's solution length. Using a hint or extra bottle
  /// ([helpersUsed] above 0) caps the result at 1 star, so skilled players
  /// have a reason to replay without help. Undo is not a helper here: it only
  /// costs moves.
  static int rate({required int moves, required int par, int helpersUsed = 0}) {
    if (helpersUsed > 0) return 1;
    final margin = _max(2, (par * 0.10).ceil());
    if (moves <= par + margin) return 3;
    if (moves <= (par * 1.4).ceil()) return 2;
    return 1;
  }

  static int _max(int a, int b) => a > b ? a : b;
}
