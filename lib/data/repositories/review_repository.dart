import 'package:shared_preferences/shared_preferences.dart';

/// How often the review card was asked for. Device-only, like settings.
abstract interface class ReviewRepository {
  int get asks;

  /// yyyymmdd of the last request, 0 if never.
  int get lastAskKey;

  Future<void> recordAsk(int dayKey);
}

class PrefsReviewRepository implements ReviewRepository {
  PrefsReviewRepository(this._prefs);

  static const _asksKey = 'review_asks';
  static const _lastKey = 'review_last_key';

  final SharedPreferences _prefs;

  @override
  int get asks => _prefs.getInt(_asksKey) ?? 0;

  @override
  int get lastAskKey => _prefs.getInt(_lastKey) ?? 0;

  @override
  Future<void> recordAsk(int dayKey) async {
    await _prefs.setInt(_asksKey, asks + 1);
    await _prefs.setInt(_lastKey, dayKey);
  }
}

/// In-memory repository for tests and builds without reviews.
class MemoryReviewRepository implements ReviewRepository {
  @override
  int asks = 0;

  @override
  int lastAskKey = 0;

  @override
  Future<void> recordAsk(int dayKey) async {
    asks++;
    lastAskKey = dayKey;
  }
}
