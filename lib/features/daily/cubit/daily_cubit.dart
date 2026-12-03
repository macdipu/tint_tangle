import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/data/repositories/daily_repository.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';

class DailyState extends Equatable {
  const DailyState({this.save = const DailySave(), this.todayKey = 0});

  final DailySave save;
  final int todayKey;

  bool get rewardAvailable => save.lastClaimKey != todayKey;
  bool get challengeDone => save.lastChallengeKey == todayKey;

  /// Rewarded-ad coin bonuses still available today.
  int get bonusAdsLeft => save.lastBonusKey == todayKey
      ? (DailyRules.bonusAdsPerDay - save.bonusCount).clamp(
          0,
          DailyRules.bonusAdsPerDay,
        )
      : DailyRules.bonusAdsPerDay;

  /// Coins the next calendar stamp pays.
  int get nextReward => DailyRules.calendarReward(save.claimCount);

  /// Position in the 7-day calendar for the next stamp (0-6).
  int get calendarDay => save.claimCount % DailyRules.calendarRewards.length;

  @override
  List<Object?> get props => [save, todayKey];
}

/// Daily reward calendar and Daily Challenge bookkeeping.
///
/// Missing a day never takes anything away: the calendar just continues and
/// only the challenge streak resets (RETENTION_HABIT_REVENUE 3).
class DailyCubit extends Cubit<DailyState> {
  DailyCubit(this._repo, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(const DailyState());

  final DailyRepository _repo;
  final DateTime Function() _clock;

  Future<void> load() async {
    emit(
      DailyState(
        save: await _repo.load(),
        todayKey: DailyRules.dateKey(_clock()),
      ),
    );
  }

  /// Claims today's stamp. Returns the coins to pay, or 0 if already claimed.
  Future<int> claimReward() async {
    await load();
    if (!state.rewardAvailable) return 0;
    final coins = state.nextReward;
    final next = state.save.copyWith(
      lastClaimKey: state.todayKey,
      claimCount: state.save.claimCount + 1,
    );
    await _repo.save(next);
    emit(DailyState(save: next, todayKey: state.todayKey));
    return coins;
  }

  /// Records one rewarded-ad bonus. Call only after the ad was watched.
  /// Returns the coins to pay, or 0 when today's cap is used up.
  Future<int> claimBonusAd() async {
    await load();
    if (state.bonusAdsLeft == 0) return 0;
    final next = state.save.copyWith(
      lastBonusKey: state.todayKey,
      bonusCount: state.save.lastBonusKey == state.todayKey
          ? state.save.bonusCount + 1
          : 1,
    );
    await _repo.save(next);
    emit(DailyState(save: next, todayKey: state.todayKey));
    return DailyRules.bonusAdCoins;
  }

  /// Records a solved Daily Challenge. Returns the coins to pay, or 0 if
  /// today's was already done.
  Future<int> completeChallenge() async {
    await load();
    if (state.challengeDone) return 0;
    final now = _clock();
    final continues =
        state.save.lastChallengeKey == DailyRules.yesterdayKey(now);
    final next = state.save.copyWith(
      lastChallengeKey: state.todayKey,
      challengeStreak: continues ? state.save.challengeStreak + 1 : 1,
    );
    await _repo.save(next);
    emit(DailyState(save: next, todayKey: state.todayKey));
    return DailyRules.challengeReward;
  }
}
