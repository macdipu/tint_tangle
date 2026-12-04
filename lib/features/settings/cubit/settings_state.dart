import 'package:equatable/equatable.dart';

/// Player toggles that change how the game answers touches, moves and looks.
class SettingsState extends Equatable {
  const SettingsState({
    required this.soundOn,
    required this.vibrationOn,
    this.reduceMotion = false,
    this.musicOn = true,
    this.colourBlind = false,
    this.remindersOn = false,
  });

  final bool soundOn;
  final bool vibrationOn;

  /// Cuts decorative motion (particles, bobbing, count-ups) and shortens
  /// pops; sound and haptic feedback stay (design §14.2 rule 8).
  final bool reduceMotion;

  /// Background music loop, separate from sound effects.
  final bool musicOn;

  /// Draws a symbol on every liquid layer so colours never have to be told
  /// apart by hue alone.
  final bool colourBlind;

  /// Opt-in daily reminders (also needs the system permission).
  final bool remindersOn;

  SettingsState copyWith({
    bool? soundOn,
    bool? vibrationOn,
    bool? reduceMotion,
    bool? musicOn,
    bool? colourBlind,
    bool? remindersOn,
  }) => SettingsState(
    soundOn: soundOn ?? this.soundOn,
    vibrationOn: vibrationOn ?? this.vibrationOn,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    musicOn: musicOn ?? this.musicOn,
    colourBlind: colourBlind ?? this.colourBlind,
    remindersOn: remindersOn ?? this.remindersOn,
  );

  @override
  List<Object> get props => [
    soundOn,
    vibrationOn,
    reduceMotion,
    musicOn,
    colourBlind,
    remindersOn,
  ];
}
