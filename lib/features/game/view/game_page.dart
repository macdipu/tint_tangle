import 'dart:async';
import 'dart:isolate';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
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
import 'package:tint_tangle/ui_kit/buttons/game_button.dart';
import 'package:tint_tangle/ui_kit/buttons/game_button_variant.dart';
import 'package:tint_tangle/ui_kit/buttons/round_icon_button.dart';

class GamePage extends StatefulWidget {
  const GamePage({required this.level, super.key});

  final int level;

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  late final Future<LevelData> _data;
  final AudioService _audio = FlameAudioService();
  int? _challengeDay;

  @override
  void initState() {
    super.initState();
    _audio.enabled = context.read<SettingsCubit>().state.soundOn;
    _data = _load(context.read<LevelRepository>());
  }

  Future<LevelData> _load(LevelRepository repo) async {
    await _audio.init();
    // Level 0 is the Daily Challenge. Remember its day: finishing after
    // midnight still credits the puzzle that was played.
    if (widget.level == 0) {
      final now = DateTime.now();
      _challengeDay = DailyRules.dateKey(now);
      return await Isolate.run(() => DailyRules.challengeLevel(now));
    }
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
            create: (context) => LevelBloc(
              level: snap.data!,
              wallet: context.read<EconomyCubit>(),
            ),
            child: _LevelView(audio: _audio, challengeDay: _challengeDay),
          );
        },
      ),
    );
  }
}

class _LevelView extends StatefulWidget {
  const _LevelView({required this.audio, this.challengeDay});

  final AudioService audio;

  /// yyyymmdd of the Daily Challenge being played, when this is one.
  final int? challengeDay;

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

  /// Set once Next is tapped so a double tap cannot navigate twice.
  bool _leaving = false;

  /// Set while the x2 ad is showing so a double tap cannot pay twice.
  bool _doubling = false;

  /// Moves on after a win. A between-levels interstitial may show first,
  /// but only when the policy allows it (never early, never mid-play).
  Future<void> _next(BuildContext context) async {
    if (_leaving) return;
    _leaving = true;
    final bloc = context.read<LevelBloc>();
    final level = bloc.state.levelNumber;
    final router = GoRouter.of(context);
    if (level == 0) {
      router.go('/'); // Daily Challenge: never any interstitial.
      return;
    }
    final ads = context.read<AdsService>();
    final policy = context.read<InterstitialPolicy>()..levelCompleted();
    final restarts = bloc.state.restarts;
    if (policy.canShow(nextLevel: level + 1, restarts: restarts) &&
        ads.interstitialReady) {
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
    if (_doubled.value || _doubling || _reward.value == 0) return;
    _doubling = true;
    try {
      final policy = context.read<InterstitialPolicy>();
      if (await ads.showRewarded(AdPlacement.doubleReward)) {
        policy.rewardedShown();
        unawaited(
          analytics.log(AnalyticsEvents.rewardedAd, {
            'placement': 'double_reward',
          }),
        );
        final bonus = _reward.value;
        _doubled.value = true;
        await economy.earn(bonus);
        if (mounted) _reward.value = bonus * 2;
      }
    } finally {
      _doubling = false;
    }
  }

  @override
  void dispose() {
    _reward.dispose();
    _doubled.dispose();
    super.dispose();
  }

  /// Feedback for a hint or extra-bottle request decided by the bloc.
  void _onHelper(BuildContext context, HelperResult result) {
    final helper = result.kind == HelperKind.hint ? 'hint' : 'extra_bottle';
    final analytics = context.read<AnalyticsService>();
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    switch (result.outcome) {
      case HelperOutcome.paidCoins:
      case HelperOutcome.paidAd:
        unawaited(
          analytics.log(AnalyticsEvents.helperUsed, {
            'helper': helper,
            'source': result.outcome == HelperOutcome.paidAd ? 'ad' : 'coins',
          }),
        );
      case HelperOutcome.noHint:
        messenger.showSnackBar(
          const SnackBar(
            content: Text('No winning move from here. Try Undo or Restart.'),
          ),
        );
      case HelperOutcome.shortOfCoins:
        // Short on coins: the player may watch an ad instead. Never forced.
        final ads = context.read<AdsService>();
        final bloc = context.read<LevelBloc>();
        final policy = context.read<InterstitialPolicy>();
        messenger.showSnackBar(
          SnackBar(
            content: const Text('Not enough coins'),
            action: ads.isReady(AdPlacement.freeHelper)
                ? SnackBarAction(
                    label: 'Watch ad',
                    onPressed: () async {
                      if (!await ads.showRewarded(AdPlacement.freeHelper)) {
                        return;
                      }
                      policy.rewardedShown();
                      // The player may have left the level during the ad.
                      if (bloc.isClosed) return;
                      bloc.add(
                        result.kind == HelperKind.hint
                            ? const HintPressed(free: true)
                            : const ExtraBottlePressed(free: true),
                      );
                    },
                  )
                : null,
          ),
        );
    }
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
      final coins = await context.read<DailyCubit>().completeChallenge(
        dayKey: widget.challengeDay,
      );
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
    // Coins first: if the app dies between the two writes, the stars are not
    // saved either and a replay pays again, so nothing is lost.
    await economy.earn(reward);
    await progress.levelCompleted(s.levelNumber, s.stars);
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<LevelBloc, LevelPlayState>(
          listenWhen: (a, b) =>
              b.helperResult != null && a.helperResult != b.helperResult,
          listener: (context, s) => _onHelper(context, s.helperResult!),
        ),
        BlocListener<LevelBloc, LevelPlayState>(
          listenWhen: (a, b) =>
              (!a.isWon && b.isWon) ||
              (a.status != LevelStatus.stuck && b.status == LevelStatus.stuck),
          listener: (context, s) {
            if (s.isWon) {
              unawaited(_onWon(context, s));
            } else {
              unawaited(
                context.read<AnalyticsService>().log(
                  AnalyticsEvents.levelStuck,
                  {'level': s.levelNumber, 'moves': s.moves},
                ),
              );
            }
          },
        ),
      ],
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
                        ? () => bloc.add(const ExtraBottlePressed())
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
                        : () => bloc.add(const HintPressed()),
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
                  ListenableBuilder(
                    // Rebuild when the x2 is used or an ad finishes loading.
                    listenable: Listenable.merge([
                      doubled,
                      context.read<AdsService>().readiness,
                    ]),
                    builder: (context, _) {
                      final ready =
                          !doubled.value &&
                          reward.value > 0 &&
                          context.read<AdsService>().isReady(
                            AdPlacement.doubleReward,
                          );
                      if (!ready) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: GameButton(
                          label: 'x2 coins (watch ad)',
                          variant: GameButtonVariant.gold,
                          width: 280,
                          onPressed: onDouble,
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 24),
                if (won)
                  GameButton(
                    label: s.levelNumber == 0 ? 'Done' : 'Next',
                    onPressed: onNext,
                  )
                else ...[
                  GameButton(
                    label: 'Undo',
                    variant: GameButtonVariant.info,
                    onPressed: s.canUndo
                        ? () => bloc.add(const UndoPressed())
                        : null,
                  ),
                  const SizedBox(height: 12),
                  GameButton(
                    label: 'Restart',
                    variant: GameButtonVariant.secondary,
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
