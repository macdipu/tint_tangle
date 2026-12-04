import 'dart:async';
import 'dart:isolate';

import 'package:flame/game.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/data/repositories/attempt_repository.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/game/attempt/level_attempt.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/flame/tint_tangle_game.dart';
import 'package:tint_tangle/features/game/widgets/attempt_keeper.dart';
import 'package:tint_tangle/features/game/widgets/game_hud.dart';
import 'package:tint_tangle/features/game/widgets/game_load_error_view.dart';
import 'package:tint_tangle/features/game/widgets/game_loading_view.dart';
import 'package:tint_tangle/features/game/widgets/game_overlay.dart';
import 'package:tint_tangle/features/game/widgets/game_pause_scope.dart';
import 'package:tint_tangle/features/game/widgets/game_tips.dart';
import 'package:tint_tangle/features/game/widgets/helper_bar.dart';
import 'package:tint_tangle/features/game/widgets/report_rect.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/features/shop/cosmetics.dart';
import 'package:tint_tangle/features/shop/cubit/cosmetics_cubit.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/services/ads/interstitial_policy.dart';
import 'package:tint_tangle/services/analytics/analytics_service.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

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
            return GameLoadErrorView(
              error: snap.error,
              onMenu: () => context.go('/'),
            );
          }
          if (!snap.hasData) {
            return GameLoadingView(levelNumber: widget.level);
          }
          final slot = LevelAttempt.slotFor(
            level: widget.level,
            challengeDay: _challengeDay,
          );
          return BlocProvider(
            create: (context) => LevelBloc(
              level: snap.data!,
              wallet: context.read<EconomyCubit>(),
              resume: context
                  .read<AttemptRepository>()
                  .load(slot)
                  ?.restore(snap.data!),
            ),
            child: AttemptKeeper(
              slot: slot,
              child: _LevelView(audio: _audio, challengeDay: _challengeDay),
            ),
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
    settings: context.read<SettingsCubit>(),
    tutorialHand: true,
  );

  @override
  void initState() {
    super.initState();
    _firstClear =
        context.read<LevelBloc>().state.levelNumber >
        context.read<ProgressCubit>().state.nextLevel - 1;
    unawaited(
      context.read<AnalyticsService>().log(AnalyticsEvents.levelStart, {
        'level': context.read<LevelBloc>().state.levelNumber,
      }),
    );
  }

  /// A first clear counts toward the next milestone; a replay of an
  /// already cleared level does not (its bar would show stale progress).
  /// Read at open, before this win is recorded.
  late final bool _firstClear;

  final ValueNotifier<int> _reward = ValueNotifier(0);
  final ValueNotifier<bool> _doubled = ValueNotifier(false);

  /// The HUD coin counter. Won coins are held on it before the balance
  /// grows, so the counter only counts up as they fly in from the win panel
  /// (see WinPanel).
  final RewardTarget _coinTarget = RewardTarget(RewardKind.coin);

  /// Coin landing sounds through this page's preloaded audio.
  late final RewardSounds _rewardSounds = RewardSounds.fromSettings(
    context.read<SettingsCubit>(),
    audio: widget.audio,
  );

  /// The box the game fills; overlay edges are measured in its
  /// coordinates, which are the game's own.
  final GlobalKey _boardSpace = GlobalKey();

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
        _coinTarget.hold(bonus);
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
    _coinTarget.dispose();
    super.dispose();
  }

  /// Feedback for a hint or extra-bottle request decided by the bloc.
  void _onHelper(BuildContext context, HelperResult result) {
    final helper = result.kind == HelperKind.hint ? 'hint' : 'extra_bottle';
    final analytics = context.read<AnalyticsService>();
    GameToast.hide(context);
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
        GameToast.show(
          context,
          message: 'No winning pour from here. Try Undo or Restart.',
        );
      case HelperOutcome.shortOfCoins:
        // Short on coins: the player may watch an ad instead. Never forced.
        final ads = context.read<AdsService>();
        final bloc = context.read<LevelBloc>();
        final policy = context.read<InterstitialPolicy>();
        final adReady = ads.isReady(AdPlacement.freeHelper);
        Future<void> watchAd() async {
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
        }

        GameToast.show(
          context,
          message: adReady
              ? 'Not enough coins. Watch an ad instead?'
              : 'Not enough coins',
          icon: adReady ? GameToastIcon.ad : GameToastIcon.coin,
          actionLabel: adReady ? 'Watch ad' : null,
          onAction: adReady ? () => unawaited(watchAd()) : null,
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
      // The page may have closed while the challenge was saved; the coins
      // are still paid, only the display is skipped.
      if (mounted) {
        _coinTarget.hold(coins);
        _reward.value = coins;
      }
      await economy.earn(coins);
      return;
    }
    final reward = CoinRules.levelReward(
      s.levelNumber,
      s.stars,
      previousStars: progress.state.stars[s.levelNumber] ?? 0,
    );
    _coinTarget.hold(reward);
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
        BlocListener<LevelBloc, LevelPlayState>(
          listenWhen: (a, b) => !a.circling && b.circling,
          listener: (context, s) => unawaited(
            context.read<AnalyticsService>().log(AnalyticsEvents.levelStuck, {
              'level': s.levelNumber,
              'moves': s.moves,
              'reason': 'loop',
            }),
          ),
        ),
        // The pause sheet can switch sound while the level is up.
        BlocListener<SettingsCubit, SettingsState>(
          listenWhen: (a, b) => a.soundOn != b.soundOn,
          listener: (context, s) => widget.audio.enabled = s.soundOn,
        ),
      ],
      child: RewardSoundsScope(
        sounds: _rewardSounds,
        child: GamePauseScope(
          onMenu: () => context.go('/'),
          // Freeze pours and effects under the sheet.
          onPausedChanged: (paused) =>
              paused ? _game.pauseEngine() : _game.resumeEngine(),
          builder: (context, pause) => GameTips(
            child: Stack(
              key: _boardSpace,
              children: [
                GameWidget(game: _game),
                SafeArea(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ReportRect(
                      relativeTo: _boardSpace,
                      onRect: (r) => _game.setOverlayEdges(hudBottom: r.bottom),
                      child: GameHud(coinTarget: _coinTarget, onPause: pause),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: ReportRect(
                    relativeTo: _boardSpace,
                    onRect: (r) => _game.setOverlayEdges(barTop: r.top),
                    child: const HelperBar(),
                  ),
                ),
                GameOverlay(
                  reward: _reward,
                  doubled: _doubled,
                  coinTarget: _coinTarget,
                  onDouble: () => _watchDouble(context),
                  onNext: () => unawaited(_next(context)),
                  onStarStamp: () => widget.audio.play(Sfx.star),
                  showMilestone: _firstClear,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
