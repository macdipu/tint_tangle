import 'dart:isolate';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/features/economy/helper_item.dart';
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
    on<UndoPackPressed>(_onUndoPack);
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

    // A locked bottle cannot be picked up or poured into: shake it.
    if (board.isLocked(index)) {
      emit(
        state.copyWith(
          invalidTick: state.invalidTick + 1,
          invalidIndex: () => index,
        ),
      );
      return;
    }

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
        undoPacksUsed: state.undoPacksUsed,
      ),
    );
  }

  /// Pays for one [kind]: an ad already watched ([free]), else a held item,
  /// else coins at the price shown ([LevelPlayState.helperPrice]). Null when
  /// none of those is possible.
  Future<_Paid?> _pay(HelperKind kind, {required bool free}) async {
    if (free) return (outcome: HelperOutcome.paidAd, coins: 0);
    if (await wallet.tryUseItem(kind.item)) {
      return (outcome: HelperOutcome.usedItem, coins: 0);
    }
    final price = state.helperPrice(kind);
    if (await wallet.trySpend(price, reason: _reasons[kind]!)) {
      return (outcome: HelperOutcome.paidCoins, coins: price);
    }
    return null;
  }

  /// Gives back what [_pay] took when the helper could not be applied.
  Future<void> _unpay(HelperKind kind, _Paid paid) async {
    switch (paid.outcome) {
      case HelperOutcome.usedItem:
        await wallet.returnItem(kind.item);
      case HelperOutcome.paidCoins:
        await wallet.refund(paid.coins);
      case HelperOutcome.paidAd:
      case HelperOutcome.noHint:
      case HelperOutcome.shortOfCoins:
        break;
    }
  }

  static const Map<HelperKind, String> _reasons = {
    HelperKind.hint: LedgerReason.hint,
    HelperKind.extraBottle: LedgerReason.extraBottle,
    HelperKind.undoPack: LedgerReason.undoPack,
  };

  void _shortOfCoins(HelperKind kind, Emitter<LevelPlayState> emit) => emit(
    state.copyWith(
      helperResult: () => _result(kind, HelperOutcome.shortOfCoins),
    ),
  );

  Future<void> _onExtraBottle(
    ExtraBottlePressed event,
    Emitter<LevelPlayState> emit,
  ) async {
    if (!state.canAddBottle || _helperBusy) return;
    _helperBusy = true;
    try {
      const kind = HelperKind.extraBottle;
      final paid = await _pay(kind, free: event.free);
      if (paid == null) return _shortOfCoins(kind, emit);
      // A pour may have started while paying: give it back.
      if (!state.canAddBottle) return await _unpay(kind, paid);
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
          helperResult: () => _result(kind, paid.outcome),
        ),
      );
    } finally {
      _helperBusy = false;
    }
  }

  Future<void> _onUndoPack(
    UndoPackPressed event,
    Emitter<LevelPlayState> emit,
  ) async {
    if (!state.canBuyUndos || _helperBusy) return;
    _helperBusy = true;
    try {
      const kind = HelperKind.undoPack;
      final paid = await _pay(kind, free: event.free);
      if (paid == null) return _shortOfCoins(kind, emit);
      if (!state.canBuyUndos) return await _unpay(kind, paid);
      emit(
        state.copyWith(
          undosLeft: state.undosLeft + HelperItem.undosPerPack,
          undoPacksUsed: state.undoPacksUsed + 1,
          helperResult: () => _result(kind, paid.outcome),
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
      final paid = await _pay(kind, free: event.free);
      if (paid == null) return _shortOfCoins(kind, emit);
      if (state.board != board || state.isWon) {
        return await _unpay(kind, paid);
      }
      emit(
        state.copyWith(
          hint: () => move,
          hintsUsed: state.hintsUsed + 1,
          selected: () => null,
          circling: false,
          helperResult: () => _result(kind, paid.outcome),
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

/// How a helper was paid, and the coins taken (to refund exactly that).
typedef _Paid = ({HelperOutcome outcome, int coins});
