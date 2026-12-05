import 'package:flutter_test/flutter_test.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/repositories/daily_repository.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/data/repositories/progress_repository.dart';
import 'package:tint_tangle/data/repositories/review_repository.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/cubit/game_session_cubit.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/review/review_prompter.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/services/ads/interstitial_policy.dart';
import 'package:tint_tangle/services/analytics/analytics_service.dart';
import 'package:tint_tangle/services/review/review_service.dart';

final _board = LevelState.fromLayers(const [
  [1, 1, 1, 1],
  [],
]);

LevelPlayState _won(int level, {int stars = 3, int restarts = 0}) =>
    LevelPlayState(
      levelNumber: level,
      initial: _board,
      board: _board,
      par: 1,
      status: LevelStatus.won,
      stars: stars,
      restarts: restarts,
    );

/// One level visit with fake services, a fixed clock and recorded calls.
class _Session {
  _Session({this.level = 7, int coins = 100, bool adsReady = true})
    : economy = EconomyCubit(Ledger(FakeEconomyRepository(coins))),
      ads = FakeAdsService(ready: adsReady);

  final int level;
  final EconomyCubit economy;
  final FakeAdsService ads;
  final progressRepo = FakeProgressRepository();
  late final progress = ProgressCubit(progressRepo);
  final dailyRepo = FakeDailyRepository();
  final now = DateTime(2026, 12, 4, 10);
  late final daily = DailyCubit(dailyRepo, clock: () => now);
  DateTime policyNow = DateTime(2026, 12, 4, 10);
  late final policy = InterstitialPolicy(clock: () => policyNow);
  final analytics = FakeAnalyticsService();
  final incoming = <int>[];
  final reviews = FakeReviewService();
  final reviewRepo = MemoryReviewRepository();
  late GameSessionCubit cubit;

  Future<GameSessionCubit> start({int? challengeDay}) async {
    await economy.load();
    await progress.load();
    return cubit = GameSessionCubit(
      level: level,
      challengeDay: challengeDay,
      economy: economy,
      progress: progress,
      daily: daily,
      ads: ads,
      policy: policy,
      analytics: analytics,
      onCoinsIncoming: incoming.add,
      review: ReviewPrompter(reviews, reviewRepo, clock: () => now),
    );
  }

  Future<void> dispose() async {
    await cubit.close();
    await economy.close();
    await progress.close();
    await daily.close();
  }
}

void main() {
  group('win', () {
    test(
      'pays the level reward, holds it first, then saves the stars',
      () async {
        final s = _Session();
        final cubit = await s.start();
        addTearDown(s.dispose);
        final reward = CoinRules.levelReward(7, 3, previousStars: 0);

        await cubit.won(_won(7));

        expect(s.incoming, [reward]);
        expect(cubit.state.reward, reward);
        expect(s.economy.state, 100 + reward);
        expect(s.progress.state.stars[7], 3);
        expect(s.analytics.names, [AnalyticsEvents.levelComplete]);
      },
    );

    test('a replay pays only new stars and is not a first clear', () async {
      final s = _Session();
      s.progressRepo.stars.addAll({for (var i = 1; i <= 7; i++) i: 1});
      final cubit = await s.start();
      addTearDown(s.dispose);
      expect(cubit.state.firstClear, isFalse);

      await cubit.won(_won(7, stars: 2));

      expect(cubit.state.reward, CoinRules.starBonus);
    });

    test('the next unplayed level is a first clear', () async {
      final s = _Session(level: 1);
      final cubit = await s.start();
      addTearDown(s.dispose);
      expect(cubit.state.firstClear, isTrue);
    });

    test('the Daily pays once and credits the day it was started', () async {
      final s = _Session(level: 0);
      final day = DailyRules.dateKey(s.now);
      final cubit = await s.start(challengeDay: day);
      addTearDown(s.dispose);

      await cubit.won(_won(0));
      expect(cubit.state.reward, DailyRules.challengeReward);
      expect(s.economy.state, 100 + DailyRules.challengeReward);
      expect(s.dailyRepo.saved.lastChallengeKey, day);

      await cubit.won(_won(0));
      expect(s.economy.state, 100 + DailyRules.challengeReward);
    });

    test('coins are still paid when the page closed mid-win', () async {
      final s = _Session(level: 0);
      final cubit = await s.start();
      final paid = cubit.won(_won(0));
      await cubit.close();
      await paid;
      expect(s.economy.state, 100 + DailyRules.challengeReward);
      expect(s.incoming, isEmpty);
      await s.economy.close();
      await s.progress.close();
      await s.daily.close();
    });
  });

  group('x2 ad', () {
    test('pays the reward again once and notes the rewarded ad', () async {
      final s = _Session();
      final cubit = await s.start();
      addTearDown(s.dispose);
      await cubit.won(_won(7));
      final reward = cubit.state.reward;

      await Future.wait([cubit.watchDouble(), cubit.watchDouble()]);

      expect(s.ads.shown, [AdPlacement.doubleReward]);
      expect(cubit.state.doubled, isTrue);
      expect(cubit.state.doubling, isFalse);
      expect(cubit.state.reward, reward * 2);
      expect(s.economy.state, 100 + reward * 2);
      expect(s.incoming, [reward, reward]);
      expect(cubit.state.canDouble, isFalse);
    });

    test('an ad closed early pays nothing and can be tried again', () async {
      final s = _Session();
      final cubit = await s.start();
      addTearDown(s.dispose);
      await cubit.won(_won(7));
      final before = s.economy.state;
      s.ads.grantsReward = false;

      await cubit.watchDouble();

      expect(s.economy.state, before);
      expect(cubit.state.canDouble, isTrue);
    });

    test('nothing to double on a replay that paid 0', () async {
      final s = _Session();
      s.progressRepo.stars.addAll({for (var i = 1; i <= 7; i++) i: 3});
      final cubit = await s.start();
      addTearDown(s.dispose);
      await cubit.won(_won(7));

      await cubit.watchDouble();

      expect(s.ads.shown, isEmpty);
    });
  });

  group('next', () {
    test('a second tap does not navigate twice', () async {
      final s = _Session();
      final cubit = await s.start();
      addTearDown(s.dispose);
      expect(await cubit.next(restarts: 0), '/play/8');
      expect(await cubit.next(restarts: 0), isNull);
    });

    test('the Daily goes home and never shows an interstitial', () async {
      final s = _Session(level: 0);
      final cubit = await s.start();
      addTearDown(s.dispose);
      expect(await cubit.next(restarts: 0), '/');
      expect(s.ads.interstitialsShown, 0);
    });

    test('no interstitial before level 21', () async {
      final s = _Session(level: 19);
      final cubit = await s.start();
      addTearDown(s.dispose);
      await cubit.next(restarts: 0);
      expect(s.ads.interstitialsShown, 0);
    });

    test(
      'an interstitial may show from level 21 when the policy allows',
      () async {
        final s = _Session(level: 30);
        final cubit = await s.start();
        addTearDown(s.dispose);
        // Two levels done since the last ad; this win makes three.
        s.policy
          ..levelCompleted()
          ..levelCompleted();
        expect(await cubit.next(restarts: 0), '/play/31');
        expect(s.ads.interstitialsShown, 1);
      },
    );

    test('no interstitial after 3+ restarts', () async {
      final s = _Session(level: 30);
      final cubit = await s.start();
      addTearDown(s.dispose);
      s.policy
        ..levelCompleted()
        ..levelCompleted();
      await cubit.next(restarts: 3);
      expect(s.ads.interstitialsShown, 0);
    });
  });

  group('review', () {
    Future<_Session> wonFirstClear(int level, {int stars = 3}) async {
      final s = _Session(level: level);
      s.progressRepo.stars.addAll({for (var i = 1; i < level; i++) i: 3});
      final cubit = await s.start();
      addTearDown(s.dispose);
      await cubit.won(_won(level, stars: stars));
      return s;
    }

    test('a first 3-star clear asks for a review on the way out', () async {
      final s = await wonFirstClear(16);
      expect(await s.cubit.next(restarts: 0), '/play/17');
      expect(s.reviews.requests, 1);
    });

    test('not after 2 stars', () async {
      final s = await wonFirstClear(16, stars: 2);
      await s.cubit.next(restarts: 0);
      expect(s.reviews.requests, 0);
    });

    test('never on the same way out as an interstitial', () async {
      final s = await wonFirstClear(30);
      s.policy
        ..levelCompleted()
        ..levelCompleted();
      await s.cubit.next(restarts: 0);
      expect(s.ads.interstitialsShown, 1);
      expect(s.reviews.requests, 0);
    });
  });

  group('helpers and analytics', () {
    test('free-helper ad pays only when watched', () async {
      final s = _Session();
      final cubit = await s.start();
      addTearDown(s.dispose);
      expect(cubit.freeHelperReady, isTrue);
      expect(await cubit.watchFreeHelper(), isTrue);
      s.ads.grantsReward = false;
      expect(await cubit.watchFreeHelper(), isFalse);
      s.ads.ready = false;
      expect(cubit.freeHelperReady, isFalse);
    });

    test('only paid helpers are logged, with their source', () async {
      final s = _Session();
      final cubit = await s.start();
      addTearDown(s.dispose);
      cubit
        ..helperUsed(
          const HelperResult(HelperKind.hint, HelperOutcome.paidCoins, 1),
        )
        ..helperUsed(
          const HelperResult(HelperKind.extraBottle, HelperOutcome.paidAd, 2),
        )
        ..helperUsed(
          const HelperResult(HelperKind.hint, HelperOutcome.shortOfCoins, 3),
        );
      await Future<void>.delayed(Duration.zero);
      expect(s.analytics.events.map((e) => e.params), [
        {'helper': 'hint', 'source': 'coins'},
        {'helper': 'extra_bottle', 'source': 'ad'},
      ]);
    });

    test('start, stuck and circling are logged', () async {
      final s = _Session();
      final cubit = await s.start();
      addTearDown(s.dispose);
      final st = _won(7);
      cubit
        ..started()
        ..stuck(st)
        ..circling(st);
      await Future<void>.delayed(Duration.zero);
      expect(s.analytics.names, [
        AnalyticsEvents.levelStart,
        AnalyticsEvents.levelStuck,
        AnalyticsEvents.levelStuck,
      ]);
      expect(s.analytics.events.last.params['reason'], 'loop');
    });

    test('restart and quit are logged; a won level is not a quit', () async {
      final s = _Session();
      final cubit = await s.start();
      addTearDown(s.dispose);
      final playing = LevelPlayState(
        levelNumber: 7,
        initial: _board,
        board: _board,
        par: 1,
        restarts: 1,
      );
      cubit
        ..restarted(playing)
        ..quit(playing)
        ..quit(_won(7));
      await Future<void>.delayed(Duration.zero);
      expect(s.analytics.names, [
        AnalyticsEvents.levelRestart,
        AnalyticsEvents.levelQuit,
      ]);
      expect(s.analytics.events.first.params['restarts'], 1);
    });

    test('winning level 2 completes the tutorial', () async {
      final s = _Session(level: TutorialLevels.count);
      final cubit = await s.start();
      addTearDown(s.dispose);
      await cubit.won(_won(TutorialLevels.count));
      expect(s.analytics.names, [
        AnalyticsEvents.levelComplete,
        AnalyticsEvents.tutorialComplete,
      ]);
    });

    test('a solved Daily is logged', () async {
      final s = _Session(level: 0);
      final cubit = await s.start(challengeDay: DailyRules.dateKey(s.now));
      addTearDown(s.dispose);
      await cubit.won(_won(0));
      expect(s.analytics.names, [
        AnalyticsEvents.levelComplete,
        AnalyticsEvents.dailyChallengeComplete,
      ]);
    });
  });
}
