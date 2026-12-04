import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tint_tangle/data/persistence/blob_store.dart';
import 'package:tint_tangle/data/repositories/daily_repository.dart';
import 'package:tint_tangle/data/repositories/progress_repository.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';

/// Players updating from a build before blobs keep everything.
void main() {
  Future<BlobStore> store(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    return BlobStore(await SharedPreferences.getInstance());
  }

  test('stars come over from the old list and keep growing', () async {
    final repo = PrefsProgressRepository(
      await store({
        'stars_v1': ['1:3', '2:1', 'junk', '3:x'],
      }),
    );
    expect(await repo.loadStars(), {1: 3, 2: 1});
    await repo.saveStars(2, 3);
    await repo.saveStars(1, 1);
    expect(await repo.loadStars(), {1: 3, 2: 3});
  });

  test('daily streaks and claims come over', () async {
    final repo = PrefsDailyRepository(
      await store({
        'daily_claim_key': 20261204,
        'daily_claim_count': 5,
        'daily_challenge_streak': 3,
      }),
    );
    final save = await repo.load();
    expect(save.lastClaimKey, 20261204);
    expect(save.claimCount, 5);
    expect(save.challengeStreak, 3);
    expect(save.lastBonusKey, 0);
    await repo.save(save.copyWith(claimCount: 6));
    expect((await repo.load()).claimCount, 6);
  });

  test('a fresh install has empty progress and daily state', () async {
    final s = await store({});
    expect(await PrefsProgressRepository(s).loadStars(), isEmpty);
    expect(await PrefsDailyRepository(s).load(), const DailySave());
  });

  test('settings come over, missing ones keep their defaults', () async {
    final s = await store({'colour_blind': true, 'sound_on': false});
    final repo = PrefsSettingsRepository(s);
    expect(repo.colourBlind, isTrue);
    expect(repo.soundOn, isFalse);
    expect(repo.musicOn, isTrue);
    await repo.saveMusicOn(value: false);
    final again = PrefsSettingsRepository(s);
    expect(again.musicOn, isFalse);
    expect(again.colourBlind, isTrue);
  });
}
