import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/data/repositories/engagement_repository.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/features/economy/ledger.dart';
import 'package:tint_tangle/features/engagement/achievement.dart';
import 'package:tint_tangle/features/engagement/cubit/engagement_state.dart';
import 'package:tint_tangle/features/engagement/engagement_rules.dart';
import 'package:tint_tangle/features/engagement/engagement_save.dart';
import 'package:tint_tangle/features/game/skip_rules.dart';

export 'engagement_state.dart';

/// Daily missions, the win streak and chests. Every reward is fixed and
/// goes through the [Ledger] with a reason code.
class EngagementCubit extends Cubit<EngagementState> {
  EngagementCubit(
    this._repo,
    this._ledger, {
    required this._cleared,
    DateTime Function()? clock,
    this._stats,
  }) : _clock = clock ?? DateTime.now,
       super(const EngagementState());

  final EngagementRepository _repo;
  final Ledger _ledger;
  final int Function() _cleared;
  final DateTime Function() _clock;

  /// Gathers achievement numbers from the other cubits; null counts only
  /// what this cubit owns.
  final AchievementStats Function()? _stats;

  AchievementStats _gather(EngagementSave s) {
    final base = _stats?.call() ?? const AchievementStats();
    return AchievementStats(
      cleared: base.cleared,
      stars: base.stars,
      ordersServed: s.ordersServed,
      bestStreak: s.bestStreak,
      challengeStreak: base.challengeStreak,
      missionsDone: s.missionsDone,
      zenSolved: s.zenSolved,
    );
  }

  Future<void> _write(EngagementSave next) async {
    if (!isClosed) {
      emit(
        EngagementState(
          save: next,
          nowMs: state.nowMs,
          cleared: state.cleared,
          loaded: true,
          stats: _gather(next),
        ),
      );
    }
    await _repo.save(next);
  }

  /// Loads the save and rolls today's missions when the day has changed.
  Future<void> load() async {
    final now = _clock();
    final saved = state.loaded ? state.save : await _repo.load();
    final today = DailyRules.dateKey(now);
    final next = EngagementRules.seen(
      EngagementRules.rollDay(saved, today),
      today,
    );
    if (!isClosed) {
      emit(
        EngagementState(
          save: next,
          nowMs: now.millisecondsSinceEpoch,
          cleared: _cleared(),
          loaded: true,
          stats: _gather(next),
        ),
      );
    }
    if (next != saved) await _repo.save(next);
  }

  EngagementSave _advance(EngagementSave s, MissionKind kind, int by) =>
      s.copyWith(
        missions: [
          for (final m in s.missions)
            if (m.kind == kind && !m.claimed) m.advance(by) else m,
        ],
      );

  /// Records a won level for missions and the streak. A win after a
  /// restart breaks the streak. Returns the streak bonus paid, or 0.
  Future<int> levelWon({
    required int stars,
    required int restarts,
    required bool usedHelpers,
  }) async {
    await load();
    var s = _advance(state.save, MissionKind.winLevels, 1);
    if (stars >= 3) s = _advance(s, MissionKind.threeStars, 1);
    if (!usedHelpers) s = _advance(s, MissionKind.noHelpers, 1);
    final streak = restarts == 0 ? s.winStreak + 1 : 0;
    s = s.copyWith(
      winStreak: streak,
      bestStreak: streak > s.bestStreak ? streak : s.bestStreak,
    );
    await _write(s);
    final bonus = EngagementRules.streakBonusFor(streak);
    await _ledger.earn(bonus, LedgerReason.winStreak);
    return bonus;
  }

  Future<void> orderServed() async {
    await load();
    final s = _advance(state.save, MissionKind.serveOrders, 1);
    await _write(s.copyWith(ordersServed: s.ordersServed + 1));
  }

  /// Moves Zen Mode on to its next level.
  Future<void> zenSolved() async {
    await load();
    await _write(state.save.copyWith(zenSolved: state.save.zenSolved + 1));
  }

  /// Skips left today.
  int get skipsLeft => SkipRules.left(
    todayKey: DailyRules.dateKey(_clock()),
    skipDay: state.save.skipDay,
    skipsThatDay: state.save.skipsThatDay,
  );

  /// Pays for a level skip and counts it against today's cap. Returns
  /// whether it was paid; false when none are left or coins are short.
  Future<bool> trySkip() async {
    await load();
    if (skipsLeft == 0) return false;
    if (!await _ledger.spend(SkipRules.price, LedgerReason.skipLevel)) {
      return false;
    }
    final today = DailyRules.dateKey(_clock());
    final s = state.save;
    await _write(
      s.copyWith(
        skipDay: today,
        skipsThatDay: s.skipDay == today ? s.skipsThatDay + 1 : 1,
      ),
    );
    return true;
  }

  /// Takes an achievement's coins, once. Returns the coins, or 0.
  Future<int> claimAchievement(Achievement a) async {
    await load();
    if (!state.claimable(a)) return 0;
    final s = state.save;
    await _write(s.copyWith(achievements: {...s.achievements, a.id}));
    await _ledger.earn(a.coins, LedgerReason.achievement);
    return a.coins;
  }

  /// Takes the welcome-back gift: coins plus a hint. Returns the coins.
  Future<int> claimReturnGift() async {
    await load();
    if (!state.save.returnGiftPending) return 0;
    await _write(state.save.copyWith(returnGiftPending: false));
    await _ledger.earn(EngagementRules.returnCoins, LedgerReason.returnGift);
    await _ledger.grantItem(HelperItem.hint, 1, LedgerReason.returnGift);
    return EngagementRules.returnCoins;
  }

  /// Takes the reward of mission [index]. Returns the coins, or 0.
  Future<int> claimMission(int index) async {
    await load();
    final s = state.save;
    if (index < 0 || index >= s.missions.length) return 0;
    final m = s.missions[index];
    if (!m.claimable) return 0;
    await _write(
      s.copyWith(
        missions: [...s.missions]..[index] = m.copyWith(claimed: true),
        missionsDone: s.missionsDone + 1,
      ),
    );
    final coins = EngagementRules.missionCoins[m.kind]!;
    await _ledger.earn(coins, LedgerReason.mission);
    return coins;
  }

  /// Opens the free chest. Returns the coins, or 0 when not ready.
  Future<int> openChest() async {
    await load();
    if (!state.chestReady) return 0;
    await _write(state.save.copyWith(lastChestMs: state.nowMs));
    await _ledger.earn(EngagementRules.chestCoins, LedgerReason.chest);
    return EngagementRules.chestCoins;
  }

  /// Opens one milestone chest: coins plus a hint. Returns the coins, or 0.
  Future<int> openMilestone() async {
    await load();
    if (state.milestonesReady == 0) return 0;
    await _write(
      state.save.copyWith(milestonesClaimed: state.save.milestonesClaimed + 1),
    );
    await _ledger.earn(EngagementRules.milestoneCoins, LedgerReason.chest);
    await _ledger.grantItem(HelperItem.hint, 1, LedgerReason.chest);
    return EngagementRules.milestoneCoins;
  }
}
