import 'dart:isolate';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/features/economy/helper_wallet.dart';
import 'package:tint_tangle/features/economy/ledger_reason.dart';
import 'package:tint_tangle/features/game/bloc/loop_detector.dart';

part 'level_event.dart';
part 'level_state.dart';

/// Finds the next move for a hint, or null when there is none.
typedef HintFinder = Future<Move?> Function(LevelState board);

/// Rules of one level in play. Pure orchestration: all game rules come from
/// `tint_engine`; the Flame view only animates what this bloc decides.
class LevelBloc extends Bloc<LevelEvent, LevelPlayState> {
  LevelBloc({
    required LevelData level,
    this.solver = const Solver(maxNodes: 30000),
    this.wallet = const FreeWallet(),
    HintFinder? findHint,
    LoopDetector? loops,
    LevelPlayState? resume,
  }) : _loops =
           loops ?? LoopDetector((resume?.board ?? level.board).canonicalKey),
       super(resume ?? LevelPlayState.start(level)) {
    // The solver can take a while on big boards: keep it off the UI thread.
    // Copy to a local so the isolate closure does not capture the bloc.
    final hintSolver = solver;
    _findHint =
        findHint ?? (board) => Isolate.run(() => hintSolver.hint(board));
    on<BottleTapped>(_onBottleTapped);
    on<PourAnimationFinished>(_onPourFinished);
    on<UndoPressed>(_onUndo);
    on<RestartPressed>(_onRestart);
    on<ExtraBottlePressed>(_onExtraBottle);
    on<HintPressed>(_onHint);
    on<CirclingDismissed>(_onCirclingDismissed);
  }

  /// Watches the current attempt for no-progress loops.
  final LoopDetector _loops;

  /// Free undos per level (SRS FR-11, LEVEL_PLAN section 5.1).
  static const maxUndos = 5;

  /// Extra bottles allowed per level without a boss (LEVEL_PLAN section 5.1).
  static const maxExtraBottles = 1;

  /// Used for hints.
  final Solver solver;

  /// Pays for helpers.
  final HelperWallet wallet;

  late final HintFinder _findHint;

  /// True while a helper request is being solved or paid, so a double tap
  /// cannot pay twice.
  bool _helperBusy = false;
  int _helperId = 0;

  HelperResult _result(HelperKind kind, HelperOutcome outcome) =>
      HelperResult(kind, outcome, ++_helperId);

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
    final next = _settle(state.copyWith(pendingMove: () => null));
    final key = next.board.canonicalKey;
    // A dead end or a win says it all; loops only matter while play goes on.
    if (_loops.visit(key) && next.status == LevelStatus.idle) {
      // Start counting afresh so the sheet does not come straight back.
      _loops.reset(key);
      emit(next.copyWith(circling: true));
      return;
    }
    emit(next);
  }

  void _onCirclingDismissed(
    CirclingDismissed event,
    Emitter<LevelPlayState> emit,
  ) {
    if (state.circling) emit(state.copyWith(circling: false));
  }

  void _onUndo(UndoPressed event, Emitter<LevelPlayState> emit) {
    if (!state.canUndo || state.status == LevelStatus.animating) return;
    final last = state.history.last;
    _loops.leave(state.board.canonicalKey);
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
          circling: false,
        ),
      ),
    );
  }

  void _onRestart(RestartPressed event, Emitter<LevelPlayState> emit) {
    if (state.status == LevelStatus.animating) return;
    // Bought bottles stay (they were paid for), and helpers already used still
    // count toward stars, so restarting cannot launder a hint into 3 stars.
    var board = state.initial;
    for (var i = 0; i < state.extraBottlesUsed; i++) {
      board = board.withExtraBottle();
    }
    _loops.reset(board.canonicalKey);
    emit(
      LevelPlayState(
        levelNumber: state.levelNumber,
        initial: state.initial,
        board: board,
        par: state.par,
        restarts: state.restarts + 1,
        extraBottlesUsed: state.extraBottlesUsed,
        hintsUsed: state.hintsUsed,
      ),
    );
  }

  Future<void> _onExtraBottle(
    ExtraBottlePressed event,
    Emitter<LevelPlayState> emit,
  ) async {
    if (!state.canAddBottle || _helperBusy) return;
    _helperBusy = true;
    try {
      const kind = HelperKind.extraBottle;
      final price = CoinRules.extraBottlePrice;
      if (!event.free &&
          !await wallet.trySpend(price, reason: LedgerReason.extraBottle)) {
        emit(
          state.copyWith(
            helperResult: () => _result(kind, HelperOutcome.shortOfCoins),
          ),
        );
        return;
      }
      // A pour may have started while paying: give the coins back.
      if (!state.canAddBottle) {
        if (!event.free) await wallet.refund(price);
        return;
      }
      final board = state.board.withExtraBottle();
      // A new bottle opens new positions: the old loop no longer applies.
      _loops.reset(board.canonicalKey);
      emit(
        state.copyWith(
          board: board,
          extraBottlesUsed: state.extraBottlesUsed + 1,
          selected: () => null,
          hint: () => null,
          status: LevelStatus.idle,
          circling: false,
          helperResult: () => _result(
            kind,
            event.free ? HelperOutcome.paidAd : HelperOutcome.paidCoins,
          ),
        ),
      );
    } finally {
      _helperBusy = false;
    }
  }

  Future<void> _onHint(HintPressed event, Emitter<LevelPlayState> emit) async {
    if (state.status == LevelStatus.animating ||
        state.isWon ||
        state.hint != null ||
        _helperBusy) {
      return;
    }
    _helperBusy = true;
    try {
      const kind = HelperKind.hint;
      final board = state.board;
      final move = await _findHint(board);
      // The player kept playing while the solver ran: that answer is stale.
      if (state.board != board || state.isWon) return;
      if (move == null) {
        emit(
          state.copyWith(
            helperResult: () => _result(kind, HelperOutcome.noHint),
          ),
        );
        return;
      }
      if (!event.free &&
          !await wallet.trySpend(
            CoinRules.hintPrice,
            reason: LedgerReason.hint,
          )) {
        emit(
          state.copyWith(
            helperResult: () => _result(kind, HelperOutcome.shortOfCoins),
          ),
        );
        return;
      }
      if (state.board != board || state.isWon) {
        if (!event.free) await wallet.refund(CoinRules.hintPrice);
        return;
      }
      emit(
        state.copyWith(
          hint: () => move,
          hintsUsed: state.hintsUsed + 1,
          selected: () => null,
          circling: false,
          helperResult: () => _result(
            kind,
            event.free ? HelperOutcome.paidAd : HelperOutcome.paidCoins,
          ),
        ),
      );
    } finally {
      _helperBusy = false;
    }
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
