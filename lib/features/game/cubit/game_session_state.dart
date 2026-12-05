import 'package:equatable/equatable.dart';

/// What the game screen knows about one visit to a level, beside the board
/// itself (that lives in LevelBloc): the coins this win paid and whether the
/// player is on the way out.
class GameSessionState extends Equatable {
  const GameSessionState({
    required this.firstClear,
    this.reward = 0,
    this.doubled = false,
    this.doubling = false,
    this.leaving = false,
    this.potions = 0,
    this.streakBonus = 0,
  });

  /// A first clear counts toward the next milestone; a replay of an already
  /// cleared level does not (its bar would show stale progress). Decided
  /// when the level opens, before the win is recorded.
  final bool firstClear;

  /// Coins this win has paid so far (doubled after the x2 ad).
  final int reward;

  /// The x2 ad was watched and paid.
  final bool doubled;

  /// The x2 ad is showing; a second tap must not pay twice.
  final bool doubling;

  /// Next was tapped; a second tap must not navigate twice.
  final bool leaving;

  /// Potions the finished bottles made for the Potion Shop.
  final int potions;

  /// Coins the win streak paid on this win.
  final int streakBonus;

  /// The x2 offer still makes sense.
  bool get canDouble => reward > 0 && !doubled && !doubling;

  GameSessionState copyWith({
    int? reward,
    bool? doubled,
    bool? doubling,
    bool? leaving,
    int? potions,
    int? streakBonus,
  }) => GameSessionState(
    firstClear: firstClear,
    reward: reward ?? this.reward,
    doubled: doubled ?? this.doubled,
    doubling: doubling ?? this.doubling,
    leaving: leaving ?? this.leaving,
    potions: potions ?? this.potions,
    streakBonus: streakBonus ?? this.streakBonus,
  );

  @override
  List<Object?> get props => [
    firstClear,
    reward,
    doubled,
    doubling,
    leaving,
    potions,
    streakBonus,
  ];
}
