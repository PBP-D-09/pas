import '../../domain/entities/review.dart';
import '../../domain/entities/reviews_page_data.dart';
import '../../domain/repositories/reviews_repository.dart';
import '../datasources/reviews_remote_data_source.dart';
import '../models/reviews_page_model.dart';

class ReviewsRepositoryImpl implements ReviewsRepository {
  const ReviewsRepositoryImpl({required this.remoteDataSource});

  final ReviewsRemoteDataSource remoteDataSource;

  @override
  Future<ReviewMenuPage> getMenus({int page = 1}) async =>
      ReviewsPageModel.menuChoicesFromJson(
        await remoteDataSource.getMenus(page),
      );

  @override
  Future<ReviewsPageData> getReviews(
    String menuUuid, {
    int page = 1,
    Map<String, String> filters = const {},
  }) async {
    final json = await remoteDataSource.getMenuReviews(
      menuUuid,
      page: page,
      filters: filters,
    );
    return ReviewsPageModel.fromJson(json);
  }

  @override
  Future<void> saveReview(
    String menuUuid,
    ReviewDraft draft, {
    int? reviewId,
  }) => remoteDataSource.saveReview(menuUuid, draft, reviewId: reviewId);

  @override
  Future<void> deleteReview(int reviewId) =>
      remoteDataSource.deleteReview(reviewId);

  @override
  Future<void> toggleHelpful(int reviewId) =>
      remoteDataSource.toggleHelpful(reviewId);
}
