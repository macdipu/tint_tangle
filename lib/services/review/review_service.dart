import 'package:in_app_review/in_app_review.dart';

/// Play in-app review card. Play decides whether it really shows (quota),
/// and the app never learns the answer, so nothing can depend on it.
abstract interface class ReviewService {
  Future<void> request();
}

class PlayReviewService implements ReviewService {
  const PlayReviewService();

  @override
  Future<void> request() async {
    try {
      final review = InAppReview.instance;
      if (await review.isAvailable()) await review.requestReview();
    } on Object {
      // No Play Store or not installed from Play: skip quietly.
    }
  }
}

class NoReviewService implements ReviewService {
  const NoReviewService();

  @override
  Future<void> request() async {}
}

/// Counts requests, for tests.
class FakeReviewService implements ReviewService {
  int requests = 0;

  @override
  Future<void> request() async => requests++;
}
