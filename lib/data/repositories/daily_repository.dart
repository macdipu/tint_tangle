import 'package:equatable/equatable.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted daily-feature progress.
class DailySave extends Equatable {
  const DailySave({
    this.lastClaimKey = 0,
    this.claimCount = 0,
    this.lastChallengeKey = 0,
    this.challengeStreak = 0,
  });

  /// yyyymmdd of the last calendar stamp claimed.
  final int lastClaimKey;
  final int claimCount;

  /// yyyymmdd of the last Daily Challenge solved.
  final int lastChallengeKey;
  final int challengeStreak;

  DailySave copyWith({
    int? lastClaimKey,
    int? claimCount,
    int? lastChallengeKey,
    int? challengeStreak,
  }) => DailySave(
    lastClaimKey: lastClaimKey ?? this.lastClaimKey,
    claimCount: claimCount ?? this.claimCount,
    lastChallengeKey: lastChallengeKey ?? this.lastChallengeKey,
    challengeStreak: challengeStreak ?? this.challengeStreak,
  );

  @override
  List<Object?> get props => [
    lastClaimKey,
    claimCount,
    lastChallengeKey,
    challengeStreak,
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
  );

  @override
  Future<void> save(DailySave save) async {
    await _prefs.setInt('daily_claim_key', save.lastClaimKey);
    await _prefs.setInt('daily_claim_count', save.claimCount);
    await _prefs.setInt('daily_challenge_key', save.lastChallengeKey);
    await _prefs.setInt('daily_challenge_streak', save.challengeStreak);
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
