import 'package:equatable/equatable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tint_tangle/data/persistence/blob_store.dart';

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
  PrefsDailyRepository(this._store);

  final BlobStore _store;

  /// Blob field name to old prefs key, for the one-time import.
  static const _legacy = {
    'lastClaimKey': 'daily_claim_key',
    'claimCount': 'daily_claim_count',
    'lastChallengeKey': 'daily_challenge_key',
    'challengeStreak': 'daily_challenge_streak',
    'lastBonusKey': 'daily_bonus_key',
    'bonusCount': 'daily_bonus_count',
    'lastPopupKey': 'daily_popup_key',
  };

  static const spec = BlobSpec(
    key: 'daily',
    version: 1,
    importLegacy: _importLegacy,
  );

  static Map<String, Object?>? _importLegacy(SharedPreferences prefs) {
    if (!_legacy.values.any(prefs.containsKey)) return null;
    return {for (final e in _legacy.entries) e.key: prefs.getInt(e.value) ?? 0};
  }

  @override
  Future<DailySave> load() async {
    final b = _store.read(spec) ?? const {};
    int read(String k) => b[k] is int ? b[k]! as int : 0;
    return DailySave(
      lastClaimKey: read('lastClaimKey'),
      claimCount: read('claimCount'),
      lastChallengeKey: read('lastChallengeKey'),
      challengeStreak: read('challengeStreak'),
      lastBonusKey: read('lastBonusKey'),
      bonusCount: read('bonusCount'),
      lastPopupKey: read('lastPopupKey'),
    );
  }

  @override
  Future<void> save(DailySave save) => _store.write(spec, {
    'lastClaimKey': save.lastClaimKey,
    'claimCount': save.claimCount,
    'lastChallengeKey': save.lastChallengeKey,
    'challengeStreak': save.challengeStreak,
    'lastBonusKey': save.lastBonusKey,
    'bonusCount': save.bonusCount,
    'lastPopupKey': save.lastPopupKey,
  });
}

/// In-memory repository for tests.
class FakeDailyRepository implements DailyRepository {
  DailySave saved = const DailySave();

  @override
  Future<DailySave> load() async => saved;

  @override
  Future<void> save(DailySave save) async => saved = save;
}
