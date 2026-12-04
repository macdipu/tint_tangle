import 'package:equatable/equatable.dart';

/// Player toggles that change how the game answers touches and moves.
class SettingsState extends Equatable {
  const SettingsState({
    required this.soundOn,
    required this.vibrationOn,
    this.reduceMotion = false,
  });

  final bool soundOn;
  final bool vibrationOn;

  /// Cuts decorative motion (particles, bobbing, count-ups) and shortens
  /// pops; sound and haptic feedback stay (design §14.2 rule 8).
  final bool reduceMotion;

  SettingsState copyWith({
    bool? soundOn,
    bool? vibrationOn,
    bool? reduceMotion,
  }) => SettingsState(
    soundOn: soundOn ?? this.soundOn,
    vibrationOn: vibrationOn ?? this.vibrationOn,
    reduceMotion: reduceMotion ?? this.reduceMotion,
  );

  @override
  List<Object> get props => [soundOn, vibrationOn, reduceMotion];
}
