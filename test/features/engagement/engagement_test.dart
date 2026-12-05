import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/data/repositories/engagement_repository.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/engagement/achievement.dart';
import 'package:tint_tangle/features/engagement/cubit/engagement_cubit.dart';
import 'package:tint_tangle/features/engagement/engagement_rules.dart';
import 'package:tint_tangle/features/engagement/engagement_save.dart';
import 'package:tint_tangle/features/game/skip_rules.dart';

void main() {
  group('rules', () {
    test('three different missions a day, the same all day', () {
      final a = EngagementRules.missionsFor(20261205);
      expect(a, hasLength(3));
      expect(a.map((m) => m.kind).toSet(), hasLength(3));
      expect(EngagementRules.missionsFor(20261205), a);
    });

    test('a new day rolls missions, a clock moved back does not', () {
      final s = EngagementRules.rollDay(const EngagementSave(), 20261205);
      expect(s.missionDay, 20261205);
      expect(EngagementRules.rollDay(s, 20261201), s);
    });

    test('streak pays at 3, 5, 10 and every 10 after', () {
      expect(
        [for (var i = 1; i <= 30; i++) EngagementRules.streakBonusFor(i)]
            .asMap()
            .entries
            .where((e) => e.value > 0)
            .map((e) => e.key + 1),
        [3, 5, 10, 20, 30],
      );
    });

    test('free chest every 4 h, not with the clock moved back', () {
      const h = 3600 * 1000;
      expect(EngagementRules.chestReady(0, 5), isTrue);
      expect(EngagementRules.chestReady(10 * h, 13 * h), isFalse);
      expect(EngagementRules.chestReady(10 * h, 14 * h), isTrue);
      expect(EngagementRules.chestReady(10 * h, 2 * h), isFalse);
    });

    test('json round trip', () {
      const save = EngagementSave(
        missionDay: 20261205,
        missions: [
          Mission(kind: MissionKind.noHelpers, target: 2, progress: 1),
        ],
        winStreak: 4,
        bestStreak: 9,
        lastChestMs: 7,
        milestonesClaimed: 2,
      );
      expect(EngagementSave.fromJson(save.toJson()), save);
    });
  });

  group('achievements and return gift', () {
    test('progress is clamped to the target', () {
      const s = AchievementStats(cleared: 80, stars: 10);
      expect(Achievement.levels50.progress(s), 50);
      expect(Achievement.levels50.done(s), isTrue);
      expect(Achievement.levels150.done(s), isFalse);
      expect(Achievement.stars300.progress(s), 10);
    });

    test('a week away sets the gift; a day away does not', () {
      final s = EngagementRules.seen(
        const EngagementSave(lastSeenDay: 20261201),
        20261202,
      );
      expect(s.returnGiftPending, isFalse);
      expect(EngagementRules.seen(s, 20261209).returnGiftPending, isTrue);
      expect(
        EngagementRules.seen(
          const EngagementSave(),
          20261209,
        ).returnGiftPending,
        isFalse,
        reason: 'first open is no return',
      );
    });
  });

  group('skip level', () {
    test('not in the tutorial, on bosses or on cleared levels', () {
      expect(SkipRules.allowed(5, firstClear: true), isFalse);
      expect(SkipRules.allowed(6, firstClear: true), isTrue);
      expect(SkipRules.allowed(10, firstClear: true), isFalse);
      expect(SkipRules.allowed(6, firstClear: false), isFalse);
      expect(SkipRules.allowed(0, firstClear: true), isFalse);
    });

    test('capped per day, nothing with the clock moved back', () {
      int left(int today) =>
          SkipRules.left(todayKey: today, skipDay: 20261205, skipsThatDay: 2);
      expect(left(20261205), 0);
      expect(left(20261206), SkipRules.perDay);
      expect(left(20261201), 0);
    });
  });

  group('cubit', () {
    late Ledger ledger;
    late FakeEngagementRepository repo;
    late DateTime now;
    var cleared = 0;

    EngagementCubit make() =>
        EngagementCubit(repo, ledger, cleared: () => cleared, clock: () => now);

    setUp(() async {
      now = DateTime(2026, 12, 5, 10);
      cleared = 0;
      ledger = Ledger(FakeEconomyRepository(0));
      await ledger.load();
      repo = FakeEngagementRepository(
        const EngagementSave(
          missionDay: 20261205,
          missions: [
            Mission(kind: MissionKind.winLevels, target: 2),
            Mission(kind: MissionKind.threeStars, target: 1),
            Mission(kind: MissionKind.serveOrders, target: 1),
          ],
        ),
      );
    });

    test('wins fill missions; a claim pays once', () async {
      final cubit = make();
      await cubit.levelWon(stars: 3, restarts: 0, usedHelpers: false);
      expect(await cubit.claimMission(0), 0, reason: '1 of 2 wins');
      expect(
        await cubit.claimMission(1),
        EngagementRules.missionCoins[MissionKind.threeStars],
      );
      expect(await cubit.claimMission(1), 0);
      await cubit.orderServed();
      expect(
        await cubit.claimMission(2),
        EngagementRules.missionCoins[MissionKind.serveOrders],
      );
      expect(ledger.coins, 45);
    });

    test('a restart breaks the streak; 3 in a row pays', () async {
      final cubit = make();
      await cubit.levelWon(stars: 1, restarts: 0, usedHelpers: true);
      await cubit.levelWon(stars: 1, restarts: 2, usedHelpers: true);
      expect(cubit.state.save.winStreak, 0);
      for (var i = 0; i < 2; i++) {
        await cubit.levelWon(stars: 1, restarts: 0, usedHelpers: true);
      }
      expect(
        await cubit.levelWon(stars: 1, restarts: 0, usedHelpers: true),
        15,
      );
      expect(cubit.state.save.bestStreak, 3);
    });

    test('achievements pay once; the return gift pays once', () async {
      final cubit = EngagementCubit(
        repo,
        ledger,
        cleared: () => 50,
        clock: () => now,
        stats: () => const AchievementStats(cleared: 50),
      );
      await cubit.load();
      expect(cubit.state.claimable(Achievement.levels50), isTrue);
      expect(await cubit.claimAchievement(Achievement.levels50), 80);
      expect(await cubit.claimAchievement(Achievement.levels50), 0);
      expect(await cubit.claimAchievement(Achievement.levels150), 0);

      repo.saved = repo.saved.copyWith(returnGiftPending: true);
      final back = make();
      expect(await back.claimReturnGift(), EngagementRules.returnCoins);
      expect(await back.claimReturnGift(), 0);
      expect(ledger.itemCount(HelperItem.hint), 1);
    });

    test('served orders and claimed missions are counted', () async {
      final cubit = make();
      await cubit.orderServed();
      await cubit.claimMission(2);
      expect(cubit.state.save.ordersServed, 1);
      expect(cubit.state.save.missionsDone, 1);
    });

    test('skips cost coins and stop at the daily cap', () async {
      ledger = Ledger(FakeEconomyRepository(SkipRules.price * 3));
      await ledger.load();
      final cubit = make();
      expect(await cubit.trySkip(), isTrue);
      expect(await cubit.trySkip(), isTrue);
      expect(await cubit.trySkip(), isFalse);
      expect(ledger.coins, SkipRules.price);
      now = now.add(const Duration(days: 1));
      expect(cubit.skipsLeft, SkipRules.perDay);
    });

    test('free chest once per 4 h; level chest every 10 levels', () async {
      final cubit = make();
      expect(await cubit.openChest(), EngagementRules.chestCoins);
      expect(await cubit.openChest(), 0);
      now = now.add(EngagementRules.chestEvery);
      expect(await cubit.openChest(), EngagementRules.chestCoins);

      expect(await cubit.openMilestone(), 0);
      cleared = 20;
      expect(await cubit.openMilestone(), EngagementRules.milestoneCoins);
      expect(await cubit.openMilestone(), EngagementRules.milestoneCoins);
      expect(await cubit.openMilestone(), 0);
      expect(ledger.itemCount(HelperItem.hint), 2);
    });
  });
}
