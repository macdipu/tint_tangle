import 'package:equatable/equatable.dart';

/// Player toggles that change how the game answers touches.
class SettingsState extends Equatable {
  const SettingsState({required this.soundOn, required this.vibrationOn});

  final bool soundOn;
  final bool vibrationOn;

  SettingsState copyWith({bool? soundOn, bool? vibrationOn}) => SettingsState(
    soundOn: soundOn ?? this.soundOn,
    vibrationOn: vibrationOn ?? this.vibrationOn,
  );

  @override
  List<Object> get props => [soundOn, vibrationOn];
}
