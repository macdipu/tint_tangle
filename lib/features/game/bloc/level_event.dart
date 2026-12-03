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

/// Adds one empty bottle (a helper; later gated behind a rewarded ad or coins).
final class ExtraBottlePressed extends LevelEvent {
  const ExtraBottlePressed();
}

/// Asks the solver for the next best move.
final class HintPressed extends LevelEvent {
  const HintPressed();
}
