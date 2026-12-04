import 'package:tint_tangle/data/repositories/review_repository.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/services/review/review_service.dart';

/// When to ask for a Play review: only right after a good moment, never
/// with a reward attached (incentivised reviews break Play policy, design
/// §11), and rarely.
abstract final class ReviewPolicy {
  /// Players have seen the first boss and the daily features by then.
  static const minLevel = 15;

  static const maxAsks = 3;

  /// Days between asks (Play also applies its own quota).
  static const gapDays = 60;

  /// A first clear with 3 stars on a normal level, past [minLevel].
  static bool goodWin({
    required int level,
    required int stars,
    required bool firstClear,
  }) => level >= minLevel && stars == 3 && firstClear;

  static bool canAsk({
    required int asks,
    required int lastAskKey,
    required DateTime now,
  }) {
    if (asks >= maxAsks) return false;
    if (lastAskKey == 0) return true;
    final last = DailyRules.dateOf(lastAskKey);
    final today = DateTime(now.year, now.month, now.day);
    // A clock moved back reads as "too soon", never as a free ask.
    return today.difference(last).inDays >= gapDays;
  }
}

/// Asks for a review after a good win, within [ReviewPolicy].
class ReviewPrompter {
  ReviewPrompter(this._service, this._repo, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final ReviewService _service;
  final ReviewRepository _repo;
  final DateTime Function() _clock;

  /// Shows the Play review card if this win qualifies. Returns whether it
  /// was requested (Play may still choose not to show it).
  Future<bool> afterWin({
    required int level,
    required int stars,
    required bool firstClear,
  }) async {
    final now = _clock();
    if (!ReviewPolicy.goodWin(
          level: level,
          stars: stars,
          firstClear: firstClear,
        ) ||
        !ReviewPolicy.canAsk(
          asks: _repo.asks,
          lastAskKey: _repo.lastAskKey,
          now: now,
        )) {
      return false;
    }
    await _repo.recordAsk(DailyRules.dateKey(now));
    await _service.request();
    return true;
  }
}
