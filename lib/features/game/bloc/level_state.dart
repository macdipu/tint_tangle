part of 'level_bloc.dart';

enum LevelStatus {
  /// Waiting for input.
  idle,

  /// A pour animation is running; input is ignored.
  animating,

  /// Level solved.
  won,

  /// No useful move left; the player must undo, restart or add a bottle.
  stuck,
}

enum HelperKind {
  hint,
  extraBottle,

  /// Five more undos once the free ones are used up.
  undoPack;

  /// The inventory item that pays for this helper.
  HelperItem get item => switch (this) {
    hint => HelperItem.hint,
    extraBottle => HelperItem.extraBottle,
    undoPack => HelperItem.undoPack,
  };
}

enum HelperOutcome {
  /// Applied and paid with coins.
  paidCoins,

  /// Applied for free (the player watched an ad first).
  paidAd,

  /// Applied using one held from the inventory.
  usedItem,

  /// The solver found no move from here; nothing was charged.
  noHint,

  /// Not enough coins; nothing applied.
  shortOfCoins,
}

/// What happened to the last helper request. [id] makes repeats distinct so
/// the view can react to each one.
class HelperResult extends Equatable {
  const HelperResult(this.kind, this.outcome, this.id);

  final HelperKind kind;
  final HelperOutcome outcome;
  final int id;

  @override
  List<Object?> get props => [kind, outcome, id];
}

/// Everything the game screen and the Flame components need to draw a level.
class LevelPlayState extends Equatable {
  const LevelPlayState({
    required this.levelNumber,
    required this.initial,
    required this.board,
    required this.par,
    this.selected,
    this.status = LevelStatus.idle,
    this.pendingMove,
    this.history = const [],
    this.hint,
    this.undosLeft = LevelBloc.maxUndos,
    this.extraBottlesUsed = 0,
    this.hintsUsed = 0,
    this.undoPacksUsed = 0,
    this.restarts = 0,
    this.invalidTick = 0,
    this.invalidIndex,
    this.stars = 0,
    this.helperResult,
    this.circling = false,
  });

  /// Fresh state for a level that has just been loaded.
  factory LevelPlayState.start(LevelData data) => LevelPlayState(
    levelNumber: data.number,
    initial: data.board,
    board: data.board,
    par: data.par,
  );

  final int levelNumber;

  /// Layout at the start of the level (used by restart).
  final LevelState initial;

  /// Current layout. Already updated while a pour animates.
  final LevelState board;

  /// Solver move count for the level.
  final int par;

  /// Bottle the player picked up, if any.
  final int? selected;
  final LevelStatus status;

  /// The pour being animated, when [status] is animating.
  final Move? pendingMove;

  /// Pours made so far, oldest first.
  final List<Move> history;

  /// Suggested next move after a hint request.
  final Move? hint;
  final int undosLeft;
  final int extraBottlesUsed;
  final int hintsUsed;

  /// Undo packs added this level (they make the next one dearer).
  final int undoPacksUsed;

  /// Coins [kind] costs now: dearer with each use this level, cheaper after
  /// several restarts (see HelperPrice).
  int helperPrice(HelperKind kind) => kind.item.priceFor(
    usedThisLevel: switch (kind) {
      HelperKind.hint => hintsUsed,
      HelperKind.extraBottle => extraBottlesUsed,
      HelperKind.undoPack => undoPacksUsed,
    },
    restarts: restarts,
  );
  final int restarts;

  /// Increases on every rejected tap so the view can play shake feedback.
  final int invalidTick;
  final int? invalidIndex;

  /// 1 to 3 once the level is won, otherwise 0.
  final int stars;

  /// Outcome of the latest hint or extra-bottle request, if any.
  final HelperResult? helperResult;

  /// The player keeps reaching the same positions without progress; the
  /// view offers the ways out, softly ("Going in circles?").
  final bool circling;

  int get moves => history.length;
  bool get isWon => status == LevelStatus.won;
  bool get canUndo => history.isNotEmpty && undosLeft > 0 && !isWon;

  /// Out of undos with moves to take back: an undo pack can be bought.
  bool get canBuyUndos =>
      history.isNotEmpty &&
      undosLeft == 0 &&
      !isWon &&
      status != LevelStatus.animating;
  bool get canAddBottle =>
      extraBottlesUsed < LevelBloc.maxExtraBottles &&
      status != LevelStatus.animating &&
      !isWon;

  LevelPlayState copyWith({
    LevelState? board,
    int? Function()? selected,
    LevelStatus? status,
    Move? Function()? pendingMove,
    List<Move>? history,
    Move? Function()? hint,
    int? undosLeft,
    int? extraBottlesUsed,
    int? hintsUsed,
    int? undoPacksUsed,
    int? restarts,
    int? invalidTick,
    int? Function()? invalidIndex,
    int? stars,
    HelperResult? Function()? helperResult,
    bool? circling,
  }) {
    return LevelPlayState(
      levelNumber: levelNumber,
      initial: initial,
      par: par,
      board: board ?? this.board,
      selected: selected != null ? selected() : this.selected,
      status: status ?? this.status,
      pendingMove: pendingMove != null ? pendingMove() : this.pendingMove,
      history: history ?? this.history,
      hint: hint != null ? hint() : this.hint,
      undosLeft: undosLeft ?? this.undosLeft,
      extraBottlesUsed: extraBottlesUsed ?? this.extraBottlesUsed,
      hintsUsed: hintsUsed ?? this.hintsUsed,
      undoPacksUsed: undoPacksUsed ?? this.undoPacksUsed,
      restarts: restarts ?? this.restarts,
      invalidTick: invalidTick ?? this.invalidTick,
      invalidIndex: invalidIndex != null ? invalidIndex() : this.invalidIndex,
      stars: stars ?? this.stars,
      helperResult: helperResult != null ? helperResult() : this.helperResult,
      circling: circling ?? this.circling,
    );
  }

  @override
  List<Object?> get props => [
    levelNumber,
    initial,
    board,
    par,
    selected,
    status,
    pendingMove,
    history,
    hint,
    undosLeft,
    extraBottlesUsed,
    hintsUsed,
    undoPacksUsed,
    restarts,
    invalidTick,
    invalidIndex,
    stars,
    helperResult,
    circling,
  ];
}
