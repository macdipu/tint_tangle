import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/app/widgets/image_button.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/flame/tint_tangle_game.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/features/shop/cosmetics.dart';
import 'package:tint_tangle/features/shop/cubit/cosmetics_cubit.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/services/ads/interstitial_policy.dart';
import 'package:tint_tangle/services/analytics/analytics_service.dart';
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
    _audio.enabled = context.read<SettingsCubit>().state;
    _data = _load(context.read<LevelRepository>());
  }

  Future<LevelData> _load(LevelRepository repo) async {
    await _audio.init();
    // Level 0 is the Daily Challenge.
    if (widget.level == 0) return DailyRules.challengeLevel(DateTime.now());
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
    backgroundKey: Cosmetics.backgroundById(
      context.read<CosmeticsCubit>().state.background,
    ).flameKey,
  );

  @override
  void initState() {
    super.initState();
    unawaited(
      context.read<AnalyticsService>().log(AnalyticsEvents.levelStart, {
        'level': context.read<LevelBloc>().state.levelNumber,
      }),
    );
  }

  final ValueNotifier<int> _reward = ValueNotifier(0);
  final ValueNotifier<bool> _doubled = ValueNotifier(false);

  /// Moves on after a win. A between-levels interstitial may show first,
  /// but only when the policy allows it (never early, never mid-play).
  Future<void> _next(BuildContext context) async {
    final bloc = context.read<LevelBloc>();
    final level = bloc.state.levelNumber;
    final router = GoRouter.of(context);
    if (level == 0) {
      router.go('/'); // Daily Challenge: never any interstitial.
      return;
    }
    final ads = context.read<AdsService>();
    final policy = context.read<InterstitialPolicy>()..levelCompleted();
    if (policy.canShow(nextLevel: level + 1) && ads.interstitialReady) {
      await ads.showInterstitial();
      policy.shown();
    }
    router.go('/play/${level + 1}');
  }

  /// Optional rewarded ad: pays the level's coins a second time.
  Future<void> _watchDouble(BuildContext context) async {
    final ads = context.read<AdsService>();
    final analytics = context.read<AnalyticsService>();
    final economy = context.read<EconomyCubit>();
    if (_doubled.value || _reward.value == 0) return;
    if (await ads.showRewarded(AdPlacement.doubleReward)) {
      unawaited(
        analytics.log(AnalyticsEvents.rewardedAd, {
          'placement': 'double_reward',
        }),
      );
      await economy.earn(_reward.value);
      _reward.value *= 2;
      _doubled.value = true;
    }
  }

  @override
  void dispose() {
    _reward.dispose();
    _doubled.dispose();
    super.dispose();
  }

  Future<void> _onWon(BuildContext context, LevelPlayState s) async {
    unawaited(
      context.read<AnalyticsService>().log(AnalyticsEvents.levelComplete, {
        'level': s.levelNumber,
        'stars': s.stars,
        'moves': s.moves,
        'par': s.par,
        'hints': s.hintsUsed,
        'extra_bottles': s.extraBottlesUsed,
        'undos': LevelBloc.maxUndos - s.undosLeft,
        'restarts': s.restarts,
      }),
    );
    final progress = context.read<ProgressCubit>();
    final economy = context.read<EconomyCubit>();
    if (s.levelNumber == 0) {
      final coins = await context.read<DailyCubit>().completeChallenge();
      _reward.value = coins;
      await economy.earn(coins);
      return;
    }
    final reward = CoinRules.levelReward(
      s.levelNumber,
      s.stars,
      previousStars: progress.state.stars[s.levelNumber] ?? 0,
    );
    _reward.value = reward;
    await progress.levelCompleted(s.levelNumber, s.stars);
    await economy.earn(reward);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<LevelBloc, LevelPlayState>(
      listenWhen: (a, b) =>
          (!a.isWon && b.isWon) ||
          (a.status != LevelStatus.stuck && b.status == LevelStatus.stuck),
      listener: (context, s) {
        if (s.isWon) {
          unawaited(_onWon(context, s));
        } else {
          unawaited(
            context.read<AnalyticsService>().log(AnalyticsEvents.levelStuck, {
              'level': s.levelNumber,
              'moves': s.moves,
            }),
          );
        }
      },
      child: Stack(
        children: [
          GameWidget(game: _game),
          const SafeArea(
            child: Align(alignment: Alignment.topCenter, child: _TopBar()),
          ),
          const Align(alignment: Alignment.bottomCenter, child: _BottomBar()),
          _Overlay(
            reward: _reward,
            doubled: _doubled,
            onDouble: () => _watchDouble(context),
            onNext: () => unawaited(_next(context)),
          ),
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
                    s.levelNumber == 0
                        ? 'Daily Challenge'
                        : 'Level ${s.levelNumber}',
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

  /// Pays [price] and then runs [action]; otherwise tells the player why not.
  Future<void> _buy(
    BuildContext context,
    String helper,
    int price,
    VoidCallback action,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final ads = context.read<AdsService>();
    final analytics = context.read<AnalyticsService>();
    final paid = await context.read<EconomyCubit>().trySpend(price);
    if (paid) {
      unawaited(
        analytics.log(AnalyticsEvents.helperUsed, {
          'helper': helper,
          'source': 'coins',
        }),
      );
      action();
      return;
    }
    // Short on coins: the player may watch an ad instead. Never forced.
    final canWatch = ads.isReady(AdPlacement.freeHelper);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Not enough coins'),
          action: canWatch
              ? SnackBarAction(
                  label: 'Watch ad',
                  onPressed: () async {
                    if (await ads.showRewarded(AdPlacement.freeHelper)) {
                      unawaited(
                        analytics.log(AnalyticsEvents.helperUsed, {
                          'helper': helper,
                          'source': 'ad',
                        }),
                      );
                      action();
                    }
                  },
                )
              : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<LevelBloc>();
    final coins = context.select<EconomyCubit, int>((c) => c.state);
    return BlocBuilder<LevelBloc, LevelPlayState>(
      builder: (context, s) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset('assets/images/icons/icon_coin.png', width: 28),
                  const SizedBox(width: 6),
                  Text(
                    '$coins',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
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
                    badge: '${CoinRules.extraBottlePrice}',
                    onPressed: s.canAddBottle
                        ? () => _buy(
                            context,
                            'extra_bottle',
                            CoinRules.extraBottlePrice,
                            () => bloc.add(const ExtraBottlePressed()),
                          )
                        : null,
                  ),
                  RoundIconButton(
                    icon: 'icon_hint',
                    base: 'round_gold',
                    badge: '${CoinRules.hintPrice}',
                    onPressed:
                        s.status == LevelStatus.animating ||
                            s.isWon ||
                            s.hint != null
                        ? null
                        : () => _buy(
                            context,
                            'hint',
                            CoinRules.hintPrice,
                            () => bloc.add(const HintPressed()),
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Overlay extends StatelessWidget {
  const _Overlay({
    required this.reward,
    required this.doubled,
    required this.onDouble,
    required this.onNext,
  });

  final ValueListenable<int> reward;
  final ValueListenable<bool> doubled;
  final VoidCallback onDouble;
  final VoidCallback onNext;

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
                if (won)
                  ValueListenableBuilder<int>(
                    valueListenable: reward,
                    builder: (context, coins, _) => coins == 0
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Image.asset(
                                  'assets/images/icons/icon_coin.png',
                                  width: 32,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '+$coins',
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                if (won)
                  ValueListenableBuilder<bool>(
                    valueListenable: doubled,
                    builder: (context, done, _) {
                      final ready =
                          !done &&
                          reward.value > 0 &&
                          context.read<AdsService>().isReady(
                            AdPlacement.doubleReward,
                          );
                      if (!ready) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: CandyButton(
                          label: 'x2 coins (watch ad)',
                          base: 'button_gold',
                          width: 280,
                          onPressed: onDouble,
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 24),
                if (won)
                  CandyButton(
                    label: s.levelNumber == 0 ? 'Done' : 'Next',
                    onPressed: onNext,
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
