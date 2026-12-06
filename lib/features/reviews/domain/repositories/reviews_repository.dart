import '../entities/review.dart';
import '../entities/reviews_page_data.dart';

abstract interface class ReviewsRepository {
  Future<ReviewMenuPage> getMenus({int page = 1});
  Future<ReviewsPageData> getReviews(
    String menuUuid, {
    int page = 1,
    Map<String, String> filters = const {},
  });
  Future<void> saveReview(String menuUuid, ReviewDraft draft, {int? reviewId});
  Future<void> deleteReview(int reviewId);
  Future<void> toggleHelpful(int reviewId);
}
