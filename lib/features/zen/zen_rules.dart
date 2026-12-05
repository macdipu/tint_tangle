import 'dart:math';

import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';

/// Zen Mode (PLAY_POLICY_HOOKS_COIN_ECONOMY, Hook 5): endless calm levels
/// with no interstitials and a few coins each. Pure so tests are easy.
abstract final class ZenRules {
  /// Levels cleared before Zen Mode opens.
  static const unlockLevel = 30;

  /// Level number the game screen uses for a Zen level (0 is the Daily).
  static const level = -1;

  /// Coins per Zen win: small, so Zen is for calm, not for farming.
  static const coins = 3;

  /// Highest level whose color count Zen follows: calm, never a spike.
  static const _maxFollow = 60;
  static const _seedBase = 7000000;
  static const _seeds = 6;

  static bool unlocked(int cleared) => cleared >= unlockLevel;

  /// One color fewer than the player's current levels, 4 to 7 colors,
  /// always two empty bottles.
  static LevelParams params(int cleared) => LevelParams(
    colors: (LevelCurve.paramsFor(max(1, min(cleared, _maxFollow))).colors - 1)
        .clamp(4, 7),
  );

  /// Zen level number [n] (how many were solved before it), the same every
  /// time for the same [n] and [cleared], so a level left half-done can be
  /// resumed. Prefers a layout whose first move cannot trap the player.
  static LevelData levelFor(int n, int cleared) {
    const generator = LevelGenerator();
    const opening = OpeningCheck();
    final p = params(cleared);
    final base = _seedBase + n * 10;
    var state = generator.generate(p, base).state;
    for (var k = 1; k < _seeds && !opening.isSafe(state); k++) {
      state = generator.generate(p, base + k).state;
    }
    final par = const Solver(maxNodes: 60000).solve(state).solutionLength;
    return LevelData(number: level, board: state, par: par);
  }
}
