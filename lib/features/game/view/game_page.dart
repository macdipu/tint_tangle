import 'package:flame/game.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/app/widgets/image_button.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/flame/tint_tangle_game.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';

class GamePage extends StatefulWidget {
  const GamePage({required this.level, super.key});

  final int level;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  late final Future<LevelData> _data;
  final AudioService _audio = FlameAudioService();

  @override
  void initState() {
    super.initState();
    _data = _load(context.read<LevelRepository>());
  }

  Future<LevelData> _load(LevelRepository repo) async {
    await _audio.init();
    return await repo.load(widget.level);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<LevelData>(
        future: _data,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Could not load level: ${snap.error}'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return BlocProvider(
            create: (_) => LevelBloc(level: snap.data!),
            child: _LevelView(audio: _audio),
          );
        },
      ),
    );
  }
}

class _LevelView extends StatefulWidget {
  const _LevelView({required this.audio});

  final AudioService audio;

  @override
  State<_LevelView> createState() => _LevelViewState();
}

class _LevelViewState extends State<_LevelView> {
  late final TintTangleGame _game = TintTangleGame(
    bloc: context.read<LevelBloc>(),
    audio: widget.audio,
  );

  @override
  Widget build(BuildContext context) {
    return BlocListener<LevelBloc, LevelPlayState>(
      listenWhen: (a, b) => !a.isWon && b.isWon,
      listener: (context, s) =>
          context.read<ProgressCubit>().levelCompleted(s.levelNumber, s.stars),
      child: Stack(
        children: [
          GameWidget(game: _game),
          const SafeArea(
            child: Align(alignment: Alignment.topCenter, child: _TopBar()),
          ),
          const Align(alignment: Alignment.bottomCenter, child: _BottomBar()),
          const _Overlay(),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LevelBloc, LevelPlayState>(
      builder: (context, s) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            RoundIconButton(
              icon: 'icon_settings',
              size: 48,
              onPressed: () => context.go('/'),
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Level ${s.levelNumber}',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text('Moves ${s.moves}  ·  Par ${s.par}'),
                ],
              ),
            ),
            RoundIconButton(
              icon: 'icon_restart',
              size: 48,
              onPressed: () =>
                  context.read<LevelBloc>().add(const RestartPressed()),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar();

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<LevelBloc>();
    return BlocBuilder<LevelBloc, LevelPlayState>(
      builder: (context, s) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              RoundIconButton(
                icon: 'icon_undo',
                badge: '${s.undosLeft}',
                onPressed: s.canUndo
                    ? () => bloc.add(const UndoPressed())
                    : null,
              ),
              RoundIconButton(
                icon: 'icon_add_bottle',
                base: 'round_green',
                onPressed: s.canAddBottle
                    ? () => bloc.add(const ExtraBottlePressed())
                    : null,
              ),
              RoundIconButton(
                icon: 'icon_hint',
                base: 'round_gold',
                onPressed: () => bloc.add(const HintPressed()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Overlay extends StatelessWidget {
  const _Overlay();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LevelBloc, LevelPlayState>(
      builder: (context, s) {
        if (s.status != LevelStatus.won && s.status != LevelStatus.stuck) {
          return const SizedBox.shrink();
        }
        final won = s.status == LevelStatus.won;
        final bloc = context.read<LevelBloc>();
        return ColoredBox(
          color: Colors.black54,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  won ? 'Solved!' : 'No moves left',
                  style: const TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (won)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 1; i <= 3; i++)
                        Image.asset(
                          i <= s.stars
                              ? 'assets/images/icons/icon_star.png'
                              : 'assets/images/icons/icon_star_empty.png',
                          width: 64,
                        ),
                    ],
                  ),
                const SizedBox(height: 24),
                if (won)
                  CandyButton(
                    label: 'Next',
                    onPressed: () => context.go('/play/${s.levelNumber + 1}'),
                  )
                else ...[
                  CandyButton(
                    label: 'Undo',
                    base: 'button_blue',
                    onPressed: s.canUndo
                        ? () => bloc.add(const UndoPressed())
                        : null,
                  ),
                  const SizedBox(height: 12),
                  CandyButton(
                    label: 'Restart',
                    base: 'button_purple',
                    onPressed: () => bloc.add(const RestartPressed()),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
