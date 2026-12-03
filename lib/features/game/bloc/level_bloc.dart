import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';

part 'level_event.dart';
part 'level_state.dart';

/// Rules of one level in play. Pure orchestration: all game rules come from
/// `tint_engine`; the Flame view only animates what this bloc decides.
class LevelBloc extends Bloc<LevelEvent, LevelPlayState> {
  LevelBloc({
    required LevelData level,
    this.solver = const Solver(maxNodes: 30000),
  }) : super(LevelPlayState.start(level)) {
    on<BottleTapped>(_onBottleTapped);
    on<PourAnimationFinished>(_onPourFinished);
    on<UndoPressed>(_onUndo);
    on<RestartPressed>(_onRestart);
    on<ExtraBottlePressed>(_onExtraBottle);
    on<HintPressed>(_onHint);
  }

  /// Free undos per level (SRS FR-11, LEVEL_PLAN section 5.1).
  static const maxUndos = 5;

  /// Extra bottles allowed per level without a boss (LEVEL_PLAN section 5.1).
  static const maxExtraBottles = 1;

  /// Used for hints.
  final Solver solver;

  void _onBottleTapped(BottleTapped event, Emitter<LevelPlayState> emit) {
    if (state.status != LevelStatus.idle && state.status != LevelStatus.stuck) {
      return;
    }
    final index = event.index;
    final board = state.board;
    if (index < 0 || index >= board.bottleCount) return;

    final selected = state.selected;

    // Nothing picked up yet: pick up a non-empty bottle.
    if (selected == null) {
      if (board.bottles[index].isEmpty) return;
      emit(state.copyWith(selected: () => index, hint: () => null));
      return;
    }

    // Tapping the picked-up bottle puts it back.
    if (selected == index) {
      emit(state.copyWith(selected: () => null));
      return;
    }

    final result = PourRules.pour(board, selected, index);
    if (result != null) {
      emit(
        state.copyWith(
          board: result.state,
          selected: () => null,
          status: LevelStatus.animating,
          pendingMove: () => result.move,
          history: [...state.history, result.move],
          hint: () => null,
        ),
      );
      return;
    }

    // Illegal pour onto a bottle with a different top color: switch pick-up.
    final target = board.bottles[index];
    final source = board.bottles[selected];
    if (!target.isEmpty && target.topColor != source.topColor) {
      emit(state.copyWith(selected: () => index, hint: () => null));
      return;
    }

    // Illegal for another reason (for example a full bottle): reject.
    emit(
      state.copyWith(
        invalidTick: state.invalidTick + 1,
        invalidIndex: () => index,
      ),
    );
  }

  void _onPourFinished(
    PourAnimationFinished event,
    Emitter<LevelPlayState> emit,
  ) {
    if (state.status != LevelStatus.animating) return;
    emit(_settle(state.copyWith(pendingMove: () => null)));
  }

  void _onUndo(UndoPressed event, Emitter<LevelPlayState> emit) {
    if (!state.canUndo || state.status == LevelStatus.animating) return;
    final last = state.history.last;
    emit(
      _settle(
        state.copyWith(
          board: PourRules.undo(state.board, last),
          history: state.history.sublist(0, state.history.length - 1),
          undosLeft: state.undosLeft - 1,
          selected: () => null,
          hint: () => null,
          pendingMove: () => null,
          status: LevelStatus.idle,
        ),
      ),
    );
  }

  void _onRestart(RestartPressed event, Emitter<LevelPlayState> emit) {
    emit(
      LevelPlayState(
        levelNumber: state.levelNumber,
        initial: state.initial,
        board: state.initial,
        par: state.par,
        restarts: state.restarts + 1,
      ),
    );
  }

  void _onExtraBottle(ExtraBottlePressed event, Emitter<LevelPlayState> emit) {
    if (!state.canAddBottle) return;
    emit(
      state.copyWith(
        board: state.board.withExtraBottle(),
        extraBottlesUsed: state.extraBottlesUsed + 1,
        selected: () => null,
        hint: () => null,
        status: LevelStatus.idle,
      ),
    );
  }

  void _onHint(HintPressed event, Emitter<LevelPlayState> emit) {
    if (state.status == LevelStatus.animating || state.isWon) return;
    final move = solver.hint(state.board);
    if (move == null) return;
    emit(
      state.copyWith(
        hint: () => move,
        hintsUsed: state.hintsUsed + 1,
        selected: () => null,
      ),
    );
  }

  /// Decides won / stuck / idle for [next] and fills in the star rating.
  LevelPlayState _settle(LevelPlayState next) {
    if (next.board.isWon) {
      return next.copyWith(
        status: LevelStatus.won,
        stars: Stars.rate(
          moves: next.moves,
          par: next.par,
          helpersUsed: next.extraBottlesUsed + next.hintsUsed,
        ),
      );
    }
    if (PourRules.isStuck(next.board)) {
      return next.copyWith(status: LevelStatus.stuck);
    }
    return next.copyWith(status: LevelStatus.idle);
  }
}
