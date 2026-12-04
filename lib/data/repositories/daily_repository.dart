import 'package:equatable/equatable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted daily-feature progress.
class DailySave extends Equatable {
  const DailySave({
    this.lastClaimKey = 0,
    this.claimCount = 0,
    this.lastChallengeKey = 0,
    this.challengeStreak = 0,
    this.lastBonusKey = 0,
    this.bonusCount = 0,
    this.lastPopupKey = 0,
  });

  /// yyyymmdd of the last calendar stamp claimed.
  final int lastClaimKey;
  final int claimCount;

  /// yyyymmdd of the last Daily Challenge solved.
  final int lastChallengeKey;
  final int challengeStreak;

  /// yyyymmdd of the last rewarded-ad coin bonus and how many were taken
  /// that day (capped per day).
  final int lastBonusKey;
  final int bonusCount;

  /// yyyymmdd of the last day the reward calendar popped up by itself, so
  /// it opens on its own at most once a day.
  final int lastPopupKey;

  DailySave copyWith({
    int? lastClaimKey,
    int? claimCount,
    int? lastChallengeKey,
    int? challengeStreak,
    int? lastBonusKey,
    int? bonusCount,
    int? lastPopupKey,
  }) => DailySave(
    lastClaimKey: lastClaimKey ?? this.lastClaimKey,
    claimCount: claimCount ?? this.claimCount,
    lastChallengeKey: lastChallengeKey ?? this.lastChallengeKey,
    challengeStreak: challengeStreak ?? this.challengeStreak,
    lastBonusKey: lastBonusKey ?? this.lastBonusKey,
    bonusCount: bonusCount ?? this.bonusCount,
    lastPopupKey: lastPopupKey ?? this.lastPopupKey,
  );

  @override
  List<Object?> get props => [
    lastClaimKey,
    claimCount,
    lastChallengeKey,
    challengeStreak,
    lastBonusKey,
    bonusCount,
    lastPopupKey,
  ];
}

abstract interface class DailyRepository {
  Future<DailySave> load();
  Future<void> save(DailySave save);
}

class PrefsDailyRepository implements DailyRepository {
  PrefsDailyRepository(this._prefs);

  final SharedPreferences _prefs;

  @override
  Future<DailySave> load() async => DailySave(
    lastClaimKey: _prefs.getInt('daily_claim_key') ?? 0,
    claimCount: _prefs.getInt('daily_claim_count') ?? 0,
    lastChallengeKey: _prefs.getInt('daily_challenge_key') ?? 0,
    challengeStreak: _prefs.getInt('daily_challenge_streak') ?? 0,
    lastBonusKey: _prefs.getInt('daily_bonus_key') ?? 0,
    bonusCount: _prefs.getInt('daily_bonus_count') ?? 0,
    lastPopupKey: _prefs.getInt('daily_popup_key') ?? 0,
  );

  @override
  Future<void> save(DailySave save) async {
    await _prefs.setInt('daily_claim_key', save.lastClaimKey);
    await _prefs.setInt('daily_claim_count', save.claimCount);
    await _prefs.setInt('daily_challenge_key', save.lastChallengeKey);
    await _prefs.setInt('daily_challenge_streak', save.challengeStreak);
    await _prefs.setInt('daily_bonus_key', save.lastBonusKey);
    await _prefs.setInt('daily_bonus_count', save.bonusCount);
    await _prefs.setInt('daily_popup_key', save.lastPopupKey);
  }
}

/// In-memory repository for tests.
class FakeDailyRepository implements DailyRepository {
  DailySave saved = const DailySave();

  @override
  Future<DailySave> load() async => saved;

  @override
  Future<void> save(DailySave save) async => saved = save;
}
