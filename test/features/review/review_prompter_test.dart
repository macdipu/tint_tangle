import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tint_tangle/data/repositories/review_repository.dart';
import 'package:tint_tangle/features/review/review_prompter.dart';
import 'package:tint_tangle/services/review/review_service.dart';

void main() {
  late FakeReviewService service;
  late MemoryReviewRepository repo;
  var now = DateTime(2026, 12, 4, 18);

  ReviewPrompter prompter() => ReviewPrompter(service, repo, clock: () => now);

  setUp(() {
    service = FakeReviewService();
    repo = MemoryReviewRepository();
    now = DateTime(2026, 12, 4, 18);
  });

  Future<bool> win({int level = 20, int stars = 3, bool first = true}) =>
      prompter().afterWin(level: level, stars: stars, firstClear: first);

  test('asks after a first 3-star clear from level 15', () async {
    expect(await win(), isTrue);
    expect(service.requests, 1);
    expect(repo.asks, 1);
    expect(repo.lastAskKey, 20261204);
  });

  test('not for early levels, fewer stars or replays', () async {
    expect(await win(level: 14), isFalse);
    expect(await win(stars: 2), isFalse);
    expect(await win(first: false), isFalse);
    expect(service.requests, 0);
  });

  test('waits 60 days between asks and stops after 3', () async {
    expect(await win(), isTrue);
    now = now.add(const Duration(days: 59));
    expect(await win(), isFalse);
    now = now.add(const Duration(days: 1));
    expect(await win(), isTrue);
    now = now.add(const Duration(days: 60));
    expect(await win(), isTrue);
    now = now.add(const Duration(days: 365));
    expect(await win(), isFalse);
    expect(service.requests, 3);
  });

  test('a clock moved back never counts as time passed', () async {
    expect(await win(), isTrue);
    now = DateTime(2025, 6, 2);
    expect(await win(), isFalse);
  });

  test('prefs repository survives a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await PrefsReviewRepository(prefs).recordAsk(20261204);
    final again = PrefsReviewRepository(prefs);
    expect(again.asks, 1);
    expect(again.lastAskKey, 20261204);
  });
}
