import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/data/repositories/daily_repository.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/features/economy/ledger.dart';

class DailyState extends Equatable {
  const DailyState({this.save = const DailySave(), this.todayKey = 0});

  final DailySave save;
  final int todayKey;

  /// The device date is earlier than a day already played: the clock was
  /// moved back. Nothing daily unlocks until the real date catches up, so
  /// switching dates back and forth cannot farm coins.
  bool get clockMovedBack =>
      todayKey <
      [
        save.lastClaimKey,
        save.lastChallengeKey,
        save.lastBonusKey,
      ].reduce((a, b) => a > b ? a : b);

  bool get rewardAvailable => !clockMovedBack && todayKey > save.lastClaimKey;

  /// The reward calendar should pop up by itself: a stamp is ready and it
  /// has not popped up yet today.
  bool get calendarPopupDue => rewardAvailable && save.lastPopupKey < todayKey;

  bool get challengeDone => clockMovedBack || save.lastChallengeKey >= todayKey;

  /// Rewarded-ad coin bonuses still available today.
  int get bonusAdsLeft {
    if (clockMovedBack) return 0;
    if (save.lastBonusKey < todayKey) return DailyRules.bonusAdsPerDay;
    return (DailyRules.bonusAdsPerDay - save.bonusCount).clamp(
      0,
      DailyRules.bonusAdsPerDay,
    );
  }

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
  DailyCubit(this._repo, {DateTime Function()? clock, this.ledger})
    : _clock = clock ?? DateTime.now,
      super(const DailyState());

  final DailyRepository _repo;

  /// Holds streak freezes; null (tests) means none.
  final Ledger? ledger;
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

  /// Records that the reward calendar was shown today, so it does not pop
  /// up by itself again until tomorrow.
  Future<void> markCalendarShown() async {
    await load();
    if (state.todayKey <= state.save.lastPopupKey) return;
    final next = state.save.copyWith(lastPopupKey: state.todayKey);
    await _repo.save(next);
    emit(DailyState(save: next, todayKey: state.todayKey));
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

  /// Records a solved Daily Challenge. [dayKey] is the day of the puzzle
  /// that was played (it may have started before midnight); defaults to
  /// today. Returns the coins to pay, or 0 if that day was already done.
  Future<int> completeChallenge({int? dayKey}) async {
    await load();
    final day = dayKey ?? state.todayKey;
    if (state.clockMovedBack ||
        day > state.todayKey ||
        state.save.lastChallengeKey >= day) {
      return 0;
    }
    final last = state.save.lastChallengeKey;
    var continues = last == DailyRules.yesterdayKey(DailyRules.dateOf(day));
    // Missed days are covered by held streak freezes, one each.
    final missed = last == 0 ? 0 : DailyRules.daysBetween(last, day) - 1;
    final freezes = ledger?.itemCount(HelperItem.streakFreeze) ?? 0;
    if (!continues && missed > 0 && missed <= freezes) {
      for (var i = 0; i < missed; i++) {
        await ledger!.useItem(HelperItem.streakFreeze);
      }
      continues = true;
    }
    final next = state.save.copyWith(
      lastChallengeKey: day,
      challengeStreak: continues ? state.save.challengeStreak + 1 : 1,
    );
    await _repo.save(next);
    emit(DailyState(save: next, todayKey: state.todayKey));
    return DailyRules.challengeReward;
  }
}
