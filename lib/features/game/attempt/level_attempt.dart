import 'package:equatable/equatable.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/zen/zen_rules.dart';

/// A level left half played, kept so the player can pick it up again after
/// the app was closed or they went back to the menu.
///
/// Only the pours and helper counts are stored. The board is rebuilt by
/// replaying the pours from the level's own layout, so a stale save (level
/// pack regenerated) or a damaged one is detected and thrown away instead of
/// showing an impossible board.
class LevelAttempt extends Equatable {
  const LevelAttempt({
    required this.slot,
    required this.initialKey,
    required this.pours,
    required this.undosLeft,
    required this.extraBottlesUsed,
    required this.hintsUsed,
    required this.restarts,
  });

  /// Bump when the stored shape changes; older saves are then ignored.
  static const version = 1;

  /// Which puzzle this is: `level:<n>`, or `daily:<yyyymmdd>` so a challenge
  /// left overnight does not carry into the next day's puzzle, or `zen`
  /// (one Zen level at a time; a stale one fails the layout check).
  static String slotFor({required int level, int? challengeDay}) =>
      switch (level) {
        0 => 'daily:$challengeDay',
        ZenRules.level => 'zen',
        _ => 'level:$level',
      };

  /// Takes what is worth keeping from [state], or null when there is
  /// nothing to resume (fresh, won).
  static LevelAttempt? capture(LevelPlayState state, {required String slot}) {
    if (state.isWon) return null;
    final fresh =
        state.history.isEmpty &&
        state.extraBottlesUsed == 0 &&
        state.hintsUsed == 0;
    if (fresh) return null;
    return LevelAttempt(
      slot: slot,
      initialKey: state.initial.canonicalKey,
      pours: [for (final m in state.history) (from: m.from, to: m.to)],
      undosLeft: state.undosLeft,
      extraBottlesUsed: state.extraBottlesUsed,
      hintsUsed: state.hintsUsed,
      restarts: state.restarts,
    );
  }

  final String slot;

  /// The level's starting layout, to spot a save from another pack.
  final String initialKey;

  /// Pours in order, by bottle index.
  final List<({int from, int to})> pours;
  final int undosLeft;
  final int extraBottlesUsed;
  final int hintsUsed;
  final int restarts;

  /// Rebuilds the play state on [level], or null when this save does not
  /// belong to it or does not replay cleanly.
  LevelPlayState? restore(LevelData level) {
    if (level.board.canonicalKey != initialKey) return null;
    if (undosLeft < 0 || undosLeft > LevelBloc.maxUndos) return null;
    if (extraBottlesUsed < 0 ||
        extraBottlesUsed > LevelBloc.maxExtraBottles ||
        hintsUsed < 0 ||
        restarts < 0) {
      return null;
    }
    // Extra bottles are appended at the end, so adding them up front keeps
    // every bottle index the same and every saved pour still legal.
    var board = level.board;
    for (var i = 0; i < extraBottlesUsed; i++) {
      board = board.withExtraBottle();
    }
    final history = <Move>[];
    for (final p in pours) {
      if (p.from < 0 ||
          p.to < 0 ||
          p.from >= board.bottleCount ||
          p.to >= board.bottleCount) {
        return null;
      }
      final result = PourRules.pour(board, p.from, p.to);
      if (result == null) return null;
      board = result.state;
      history.add(result.move);
    }
    // A finished board is a win, not something to resume.
    if (board.isWon) return null;
    return LevelPlayState(
      levelNumber: level.number,
      initial: level.board,
      board: board,
      par: level.par,
      status: PourRules.isStuck(board) ? LevelStatus.stuck : LevelStatus.idle,
      history: history,
      undosLeft: undosLeft,
      extraBottlesUsed: extraBottlesUsed,
      hintsUsed: hintsUsed,
      restarts: restarts,
    );
  }

  Map<String, Object?> toJson() => {
    'v': version,
    'slot': slot,
    'initial': initialKey,
    'pours': [
      for (final p in pours) [p.from, p.to],
    ],
    'undosLeft': undosLeft,
    'extra': extraBottlesUsed,
    'hints': hintsUsed,
    'restarts': restarts,
  };

  /// Parses a stored save; null for anything unexpected (never throws).
  static LevelAttempt? fromJson(Object? json) {
    if (json is! Map) return null;
    if (json['v'] != version) return null;
    final slot = json['slot'];
    final initial = json['initial'];
    final rawPours = json['pours'];
    final undosLeft = json['undosLeft'];
    final extra = json['extra'];
    final hints = json['hints'];
    final restarts = json['restarts'];
    if (slot is! String ||
        initial is! String ||
        rawPours is! List ||
        undosLeft is! int ||
        extra is! int ||
        hints is! int ||
        restarts is! int) {
      return null;
    }
    final pours = <({int from, int to})>[];
    for (final p in rawPours) {
      if (p is! List || p.length != 2) return null;
      final from = p[0];
      final to = p[1];
      if (from is! int || to is! int) return null;
      pours.add((from: from, to: to));
    }
    return LevelAttempt(
      slot: slot,
      initialKey: initial,
      pours: pours,
      undosLeft: undosLeft,
      extraBottlesUsed: extra,
      hintsUsed: hints,
      restarts: restarts,
    );
  }

  @override
  List<Object?> get props => [
    slot,
    initialKey,
    pours,
    undosLeft,
    extraBottlesUsed,
    hintsUsed,
    restarts,
  ];
}
