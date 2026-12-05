part of 'level_bloc.dart';

sealed class LevelEvent extends Equatable {
  const LevelEvent();

  @override
  List<Object?> get props => [];
}

/// The player tapped bottle [index].
final class BottleTapped extends LevelEvent {
  const BottleTapped(this.index);

  final int index;

  @override
  List<Object?> get props => [index];
}

/// The view finished animating the pending pour.
final class PourAnimationFinished extends LevelEvent {
  const PourAnimationFinished();
}

final class UndoPressed extends LevelEvent {
  const UndoPressed();
}

final class RestartPressed extends LevelEvent {
  const RestartPressed();
}

/// Adds one empty bottle. Costs coins unless [free] (already paid by an ad).
final class ExtraBottlePressed extends LevelEvent {
  const ExtraBottlePressed({this.free = false});

  final bool free;

  @override
  List<Object?> get props => [free];
}

/// Asks the solver for the next best move. Costs coins only when a move is
/// found, unless [free] (already paid by an ad).
final class HintPressed extends LevelEvent {
  const HintPressed({this.free = false});

  final bool free;

  @override
  List<Object?> get props => [free];
}

/// Adds [HelperItem.undosPerPack] undos once the free ones are used up. Uses
/// a held pack, else coins, unless [free] (already paid by an ad).
final class UndoPackPressed extends LevelEvent {
  const UndoPackPressed({this.free = false});

  final bool free;

  @override
  List<Object?> get props => [free];
}

/// The player closed the "Going in circles?" sheet to keep trying.
final class CirclingDismissed extends LevelEvent {
  const CirclingDismissed();
}
