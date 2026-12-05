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
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/engagement/cubit/engagement_cubit.dart';
import 'package:tint_tangle/features/game/attempt/level_attempt.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/cubit/game_session_cubit.dart';
import 'package:tint_tangle/features/game/flame/tint_tangle_game.dart';
import 'package:tint_tangle/features/game/skip_rules.dart';
import 'package:tint_tangle/features/game/widgets/attempt_keeper.dart';
import 'package:tint_tangle/features/game/widgets/game_hud.dart';
import 'package:tint_tangle/features/game/widgets/game_load_error_view.dart';
import 'package:tint_tangle/features/game/widgets/game_loading_view.dart';
import 'package:tint_tangle/features/game/widgets/game_overlay.dart';
import 'package:tint_tangle/features/game/widgets/game_pause_scope.dart';
import 'package:tint_tangle/features/game/widgets/game_tips.dart';
import 'package:tint_tangle/features/game/widgets/helper_bar.dart';
import 'package:tint_tangle/features/game/widgets/pause_sheet.dart';
import 'package:tint_tangle/features/game/widgets/report_rect.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/potion_shop/cubit/potion_shop_cubit.dart';
import 'package:tint_tangle/features/review/review_prompter.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/features/store/catalog/catalog.dart';
import 'package:tint_tangle/features/store/cubit/look_cubit.dart';
import 'package:tint_tangle/features/store/store_nudge.dart';
import 'package:tint_tangle/features/store/store_strings.dart';
import 'package:tint_tangle/features/zen/zen_rules.dart';
import 'package:tint_tangle/l10n/l10n.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/services/ads/interstitial_policy.dart';
import 'package:tint_tangle/services/analytics/analytics_service.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/services/haptics/game_haptics.dart';
import 'package:tint_tangle/services/haptics/haptics_service.dart';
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
    // Read before any await: the context must not be used across gaps.
    final zen = widget.level == ZenRules.level;
    final engagement = zen ? context.read<EngagementCubit>() : null;
    final cleared = zen ? context.read<ProgressCubit>().state.nextLevel - 1 : 0;
    await _audio.init();
    // Level 0 is the Daily Challenge. Remember its day: finishing after
    // midnight still credits the puzzle that was played.
    if (widget.level == 0) {
      final now = DateTime.now();
      _challengeDay = DailyRules.dateKey(now);
      return await Isolate.run(() => DailyRules.challengeLevel(now));
    }
    if (engagement != null) {
      await engagement.load();
      final n = engagement.state.save.zenSolved;
      return await Isolate.run(() => ZenRules.levelFor(n, cleared));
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
    look: context.read<LookCubit>().state,
    settings: context.read<SettingsCubit>(),
    tutorialHand: true,
    haptics: GameHaptics(
      const SystemHapticsService(),
      () => context.read<SettingsCubit>().state.vibrationOn,
    ),
  );

  late final GameSessionCubit _session = GameSessionCubit(
    level: context.read<LevelBloc>().state.levelNumber,
    challengeDay: widget.challengeDay,
    economy: context.read<EconomyCubit>(),
    progress: context.read<ProgressCubit>(),
    daily: context.read<DailyCubit>(),
    ads: context.read<AdsService>(),
    policy: context.read<InterstitialPolicy>(),
    analytics: context.read<AnalyticsService>(),
    onCoinsIncoming: _coinTarget.hold,
    review: context.read<ReviewPrompter>(),
    shop: context.read<PotionShopCubit>(),
    engagement: context.read<EngagementCubit>(),
  )..started();

  /// The win panel animates coin flights from these (see WinPanel); they
  /// mirror the session state.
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

  Future<void> _next(BuildContext context) async {
    final router = GoRouter.of(context);
    final route = await _session.next(
      restarts: context.read<LevelBloc>().state.restarts,
    );
    if (route != null) router.go(route);
  }

  @override
  void dispose() {
    unawaited(_session.close());
    _reward.dispose();
    _doubled.dispose();
    _coinTarget.dispose();
    super.dispose();
  }

  /// Feedback for a helper request (hint, extra bottle, undo pack) decided
  /// by the bloc.
  void _onHelper(BuildContext context, HelperResult result) {
    _session.helperUsed(result);
    GameToast.hide(context);
    switch (result.outcome) {
      case HelperOutcome.paidCoins:
      case HelperOutcome.paidAd:
      case HelperOutcome.usedItem:
        break;
      case HelperOutcome.noHint:
        GameToast.show(context, message: context.l10n.gameNoHint);
      case HelperOutcome.shortOfCoins:
        // Short on coins: the player may watch an ad instead. Never forced.
        final bloc = context.read<LevelBloc>();
        final adReady = _session.freeHelperReady;
        Future<void> watchAd() async {
          if (!await _session.watchFreeHelper()) return;
          // The player may have left the level during the ad.
          if (bloc.isClosed) return;
          bloc.add(switch (result.kind) {
            HelperKind.hint => const HintPressed(free: true),
            HelperKind.extraBottle => const ExtraBottlePressed(free: true),
            HelperKind.undoPack => const UndoPackPressed(free: true),
          });
        }

        GameToast.show(
          context,
          message: adReady
              ? context.l10n.gameShortWatchAd
              : context.l10n.gameShortOfCoins,
          icon: adReady ? GameToastIcon.ad : GameToastIcon.coin,
          actionLabel: adReady ? context.l10n.gameWatchAd : null,
          onAction: adReady ? () => unawaited(watchAd()) : null,
        );
    }
  }

  /// A win that makes a new look affordable says so (design §8). The
  /// ledger pays in the same turn as the announcement, so by the time this
  /// listener runs the balance already holds [reward].
  void _storeNudge(int reward) {
    final ledger = context.read<EconomyCubit>().ledger;
    final items = StoreNudge.newlyAffordable(
      context.read<Catalog>(),
      ledger.save,
      before: ledger.coins - reward,
      clearedLevel: context.read<ProgressCubit>().state.nextLevel - 1,
    );
    if (items.isEmpty) return;
    GameToast.show(
      context,
      message: context.l10n.gameCanBuy(StoreStrings.name(items.first)),
      icon: GameToastIcon.coin,
    );
  }

  SkipOffer? _skipOffer() {
    final level = context.read<LevelBloc>().state.levelNumber;
    if (!SkipRules.allowed(level, firstClear: _session.state.firstClear)) {
      return null;
    }
    final left = context.read<EngagementCubit>().skipsLeft;
    return left == 0 ? null : (price: SkipRules.price, left: left);
  }

  /// Pays for the skip, records the level as cleared with no stars and
  /// moves on.
  Future<void> _skip() async {
    final level = context.read<LevelBloc>().state.levelNumber;
    final progress = context.read<ProgressCubit>();
    final router = GoRouter.of(context);
    if (!await context.read<EngagementCubit>().trySkip()) {
      if (mounted) {
        GameToast.show(
          context,
          message: context.l10n.gameShortOfCoins,
          icon: GameToastIcon.coin,
        );
      }
      return;
    }
    await progress.levelCompleted(level, 0);
    router.go(
      level >= LevelPlan.lastLevel ? '/more-soon' : '/play/${level + 1}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _session,
      child: MultiBlocListener(
        listeners: [
          BlocListener<GameSessionCubit, GameSessionState>(
            listener: (context, s) {
              _reward.value = s.reward;
              _doubled.value = s.doubled;
            },
          ),
          BlocListener<GameSessionCubit, GameSessionState>(
            listenWhen: (a, b) => a.reward == 0 && b.reward > 0,
            listener: (context, s) => _storeNudge(s.reward),
          ),
          BlocListener<GameSessionCubit, GameSessionState>(
            listenWhen: (a, b) => a.streakBonus == 0 && b.streakBonus > 0,
            listener: (context, s) => GameToast.show(
              context,
              message: context.l10n.gameStreakBonus(s.streakBonus),
              icon: GameToastIcon.coin,
            ),
          ),
          BlocListener<GameSessionCubit, GameSessionState>(
            listenWhen: (a, b) => a.potions == 0 && b.potions > 0,
            listener: (context, s) => GameToast.show(
              context,
              message: s.potions == 1
                  ? context.l10n.gamePotionsOne
                  : context.l10n.gamePotionsMany(s.potions),
            ),
          ),
          BlocListener<LevelBloc, LevelPlayState>(
            listenWhen: (a, b) =>
                b.helperResult != null && a.helperResult != b.helperResult,
            listener: (context, s) => _onHelper(context, s.helperResult!),
          ),
          BlocListener<LevelBloc, LevelPlayState>(
            listenWhen: (a, b) =>
                (!a.isWon && b.isWon) ||
                (a.status != LevelStatus.stuck &&
                    b.status == LevelStatus.stuck),
            listener: (context, s) =>
                s.isWon ? unawaited(_session.won(s)) : _session.stuck(s),
          ),
          BlocListener<LevelBloc, LevelPlayState>(
            listenWhen: (a, b) => !a.circling && b.circling,
            listener: (context, s) => _session.circling(s),
          ),
          BlocListener<LevelBloc, LevelPlayState>(
            listenWhen: (a, b) => b.restarts > a.restarts,
            listener: (context, s) => _session.restarted(s),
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
            onMenu: () {
              _session.quit(context.read<LevelBloc>().state);
              context.go('/');
            },
            skipOffer: _skipOffer,
            onSkip: () => unawaited(_skip()),
            // Freeze pours and effects under the sheet.
            onPausedChanged: (paused) =>
                paused ? _game.pauseEngine() : _game.resumeEngine(),
            builder: (context, pause) => GameTips(
              child: Stack(
                key: _boardSpace,
                children: [
                  // The canvas says nothing to a screen reader on its own;
                  // this gives the board a spoken summary.
                  BlocSelector<LevelBloc, LevelPlayState, (int, int)>(
                    selector: (s) => (
                      s.board.bottleCount,
                      s.board.bottles.where((b) => b.isComplete).length,
                    ),
                    builder: (context, counts) => Semantics(
                      label: context.l10n.boardSemantics(counts.$1, counts.$2),
                      child: GameWidget(game: _game),
                    ),
                  ),
                  SafeArea(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ReportRect(
                        relativeTo: _boardSpace,
                        onRect: (r) =>
                            _game.setOverlayEdges(hudBottom: r.bottom),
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
                    onDouble: _session.watchDouble,
                    onNext: () => unawaited(_next(context)),
                    onStarStamp: () {
                      widget.audio.play(Sfx.star);
                      _game.haptics.star();
                    },
                    showMilestone: _session.state.firstClear,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
