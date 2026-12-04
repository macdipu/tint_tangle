import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/services/haptics/haptics_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Solvable 3-bottle puzzle with room to move.
LevelData puzzle({int number = 7}) => LevelData(
  number: number,
  board: LevelState.fromLayers(const [
    [1, 2, 1, 2],
    [2, 1, 2, 1],
    [],
  ]),
  par: 5,
);

/// Game-screen pieces with fake services: blocs, ads, recorded taps and
/// reward sounds, a root overlay for coin bursts.
class GameHarness {
  GameHarness({int coins = 500, bool adsReady = true})
    : economy = EconomyCubit(Ledger(FakeEconomyRepository(coins))),
      ads = FakeAdsService(ready: adsReady);

  final EconomyCubit economy;
  final FakeAdsService ads;
  final settings = SettingsCubit(FakeSettingsRepository());
  final audio = NoopAudioService();
  final rewardAudio = NoopAudioService();
  final haptics = FakeHapticsService();
  LevelBloc? bloc;

  /// Loads the coin balance into the cubit (it starts at 0).
  Future<void> load() => economy.load();

  Widget wrap(Widget child, {bool reduceMotion = false, LevelData? level}) {
    final bloc = this.bloc ??= LevelBloc(level: level ?? puzzle());
    return RepositoryProvider<AdsService>.value(
      value: ads,
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: economy),
          BlocProvider.value(value: settings),
          BlocProvider.value(value: bloc),
        ],
        child: GameFeedbackScope(
          feedback: GameFeedback(
            audio: audio,
            haptics: haptics,
            soundOn: () => true,
            vibrationOn: () => true,
          ),
          child: RewardSoundsScope(
            sounds: RewardSounds(audio: rewardAudio, soundOn: () => true),
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(disableAnimations: reduceMotion),
                child: child!,
              ),
              home: Scaffold(body: child),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> dispose() async {
    await bloc?.close();
    await economy.close();
    await settings.close();
  }
}
