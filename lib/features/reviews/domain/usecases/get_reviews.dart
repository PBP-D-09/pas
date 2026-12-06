import '../entities/reviews_page_data.dart';
import '../repositories/reviews_repository.dart';

class GetReviews {
  const GetReviews(this.repository);

  final ReviewsRepository repository;

  Future<ReviewsPageData> call(
    String menuUuid, {
    int page = 1,
    Map<String, String> filters = const {},
  }) => repository.getReviews(menuUuid, page: page, filters: filters);
}
