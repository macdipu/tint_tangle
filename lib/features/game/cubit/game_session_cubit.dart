import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_engine/tint_engine.dart' show TutorialLevels;
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/economy/ledger_reason.dart';
import 'package:tint_tangle/features/engagement/cubit/engagement_cubit.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/cubit/game_session_state.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/potion_shop/cubit/potion_shop_cubit.dart';
import 'package:tint_tangle/features/review/review_prompter.dart';
import 'package:tint_tangle/features/zen/zen_rules.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/services/ads/interstitial_policy.dart';
import 'package:tint_tangle/services/analytics/analytics_service.dart';

export 'game_session_state.dart';

/// Everything a level visit does outside the board: pays the win, offers
/// the x2 and free-helper ads, decides whether an interstitial may show on
/// the way to the next level, and logs analytics. The page only turns the
/// results into toasts, sounds and navigation.
class GameSessionCubit extends Cubit<GameSessionState> {
  GameSessionCubit({
    required this.level,
    required this._economy,
    required ProgressCubit progress,
    required this._daily,
    required this._ads,
    required this._policy,
    required this._analytics,
    this.challengeDay,
    this.onCoinsIncoming,
    this._review,
    this._shop,
    this._engagement,
  }) : _progress = progress,
       super(
         GameSessionState(firstClear: level > progress.state.nextLevel - 1),
       );

  /// Level number; 0 is the Daily Challenge.
  final int level;

  /// yyyymmdd of the Daily Challenge being played, when this is one, so a
  /// finish after midnight still credits the puzzle that was played.
  final int? challengeDay;

  /// Called with won coins just before the balance grows, so the HUD
  /// counter can hold them and count up as they fly in (see WinPanel).
  final void Function(int coins)? onCoinsIncoming;

  final EconomyCubit _economy;
  final ProgressCubit _progress;
  final DailyCubit _daily;
  final AdsService _ads;
  final InterstitialPolicy _policy;
  final AnalyticsService _analytics;
  final ReviewPrompter? _review;

  /// Stocks potions from the finished bottles; null in tests that do not
  /// care about the shop.
  final PotionShopCubit? _shop;

  /// Counts wins for missions and the streak; null in tests that do not
  /// care.
  final EngagementCubit? _engagement;

  /// Stars of this visit's win, for the review prompt on the way out.
  int _wonStars = 0;

  bool get _isDaily => level == 0;
  bool get _isZen => level == ZenRules.level;

  void _log(String name, Map<String, Object> params) =>
      unawaited(_analytics.log(name, params));

  /// Win payments may finish after the page has closed; the coins are paid
  /// anyway, only the display is skipped.
  void _emitIfOpen(GameSessionState s) {
    if (!isClosed) emit(s);
  }

  void _incoming(int coins) {
    if (!isClosed) onCoinsIncoming?.call(coins);
  }

  void started() => _log(AnalyticsEvents.levelStart, {'level': level});

  void stuck(LevelPlayState s) => _log(AnalyticsEvents.levelStuck, {
    'level': s.levelNumber,
    'moves': s.moves,
  });

  void circling(LevelPlayState s) => _log(AnalyticsEvents.levelStuck, {
    'level': s.levelNumber,
    'moves': s.moves,
    'reason': 'loop',
  });

  void restarted(LevelPlayState s) => _log(AnalyticsEvents.levelRestart, {
    'level': s.levelNumber,
    'moves': s.moves,
    'restarts': s.restarts,
  });

  /// Leaving from the pause sheet. A won level was already logged as
  /// complete, so only an unfinished one counts as a quit.
  void quit(LevelPlayState s) {
    if (s.isWon) return;
    _log(AnalyticsEvents.levelQuit, {
      'level': s.levelNumber,
      'moves': s.moves,
      'hints': s.hintsUsed,
      'undos': LevelBloc.maxUndos - s.undosLeft,
      'restarts': s.restarts,
    });
  }

  /// Logs a paid helper. Other outcomes need only feedback on screen.
  void helperUsed(HelperResult result) {
    final source = switch (result.outcome) {
      HelperOutcome.paidAd => 'ad',
      HelperOutcome.paidCoins => 'coins',
      HelperOutcome.usedItem => 'inventory',
      HelperOutcome.noHint || HelperOutcome.shortOfCoins => null,
    };
    if (source == null) return;
    _log(AnalyticsEvents.helperUsed, {
      'helper': result.kind.item.id,
      'source': source,
    });
  }

  /// Pays the win and records it.
  Future<void> won(LevelPlayState s) async {
    _wonStars = s.stars;
    _log(AnalyticsEvents.levelComplete, {
      'level': s.levelNumber,
      'stars': s.stars,
      'moves': s.moves,
      'par': s.par,
      'hints': s.hintsUsed,
      'extra_bottles': s.extraBottlesUsed,
      'undos': LevelBloc.maxUndos - s.undosLeft,
      'restarts': s.restarts,
    });
    if (s.levelNumber == TutorialLevels.count && !_isDaily && !_isZen) {
      _log(AnalyticsEvents.tutorialComplete, {'stars': s.stars});
    }
    unawaited(_stockPotions(s));
    unawaited(_countWin(s));
    if (_isZen) {
      _incoming(ZenRules.coins);
      _emitIfOpen(state.copyWith(reward: ZenRules.coins));
      await _economy.earn(ZenRules.coins, reason: LedgerReason.zen);
      await _engagement?.zenSolved();
      return;
    }
    if (_isDaily) {
      final coins = await _daily.completeChallenge(dayKey: challengeDay);
      _log(AnalyticsEvents.dailyChallengeComplete, {
        'stars': s.stars,
        'moves': s.moves,
      });
      _incoming(coins);
      _emitIfOpen(state.copyWith(reward: coins));
      await _economy.earn(coins, reason: LedgerReason.dailyChallenge);
      return;
    }
    final previous = _progress.state.stars[s.levelNumber] ?? 0;
    final reward = CoinRules.levelReward(
      s.levelNumber,
      s.stars,
      previousStars: previous,
    );
    _incoming(reward);
    _emitIfOpen(state.copyWith(reward: reward));
    // Coins first: if the app dies between the two writes, the stars are not
    // saved either and a replay pays again, so nothing is lost.
    await _economy.earn(
      reward,
      reason: previous > 0 ? LedgerReason.starBonus : LedgerReason.levelWin,
    );
    await _progress.levelCompleted(s.levelNumber, s.stars);
  }

  Future<void> _countWin(LevelPlayState s) async {
    final bonus =
        await _engagement?.levelWon(
          stars: s.stars,
          restarts: s.restarts,
          usedHelpers: s.hintsUsed + s.extraBottlesUsed > 0,
        ) ??
        0;
    if (bonus > 0) _emitIfOpen(state.copyWith(streakBonus: bonus));
  }

  Future<void> _stockPotions(LevelPlayState s) async {
    final made = await _shop?.levelWon(s.board);
    final count = made?.values.fold(0, (a, b) => a + b) ?? 0;
    if (count > 0) _emitIfOpen(state.copyWith(potions: count));
  }

  /// Optional rewarded ad: pays the win's coins a second time.
  Future<void> watchDouble() async {
    if (!state.canDouble) return;
    emit(state.copyWith(doubling: true));
    try {
      if (!await _ads.showRewarded(AdPlacement.doubleReward)) return;
      _policy.rewardedShown();
      final bonus = state.reward;
      _incoming(bonus);
      _emitIfOpen(state.copyWith(doubled: true, reward: bonus * 2));
      await _economy.earn(bonus, reason: LedgerReason.doubleReward);
    } finally {
      _emitIfOpen(state.copyWith(doubling: false));
    }
  }

  /// Whether the free-helper ad can be offered right now.
  bool get freeHelperReady => _ads.isReady(AdPlacement.freeHelper);

  /// Shows the free-helper ad. True only when it was watched to the end.
  Future<bool> watchFreeHelper() async {
    if (!await _ads.showRewarded(AdPlacement.freeHelper)) return false;
    _policy.rewardedShown();
    return true;
  }

  /// Leaves after a win: returns the route to go to, or null when already
  /// leaving. A between-levels interstitial may show first, but only when
  /// the policy allows it (never early, never mid-play, never on the Daily).
  /// Otherwise, after a first 3-star clear, the Play review card may show
  /// (never both on one way out, and never with a reward).
  Future<String?> next({required int restarts}) async {
    if (state.leaving) return null;
    emit(state.copyWith(leaving: true));
    if (_isDaily) return '/';
    // Zen never shows interstitials; each next Zen level gets its own
    // location so the page is rebuilt.
    if (_isZen) return '/zen?n=${DateTime.now().millisecondsSinceEpoch}';
    _policy.levelCompleted();
    if (_policy.canShow(nextLevel: level + 1, restarts: restarts) &&
        _ads.interstitialReady) {
      await _ads.showInterstitial();
      _policy.shown();
    } else {
      await _review?.afterWin(
        level: level,
        stars: _wonStars,
        firstClear: state.firstClear,
      );
    }
    if (level >= LevelPlan.lastLevel) return '/more-soon';
    return '/play/${level + 1}';
  }
}
