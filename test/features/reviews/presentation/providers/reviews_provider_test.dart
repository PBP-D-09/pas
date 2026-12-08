import 'package:flutter_test/flutter_test.dart';
import 'package:sustainabowl_mobile/features/reviews/data/models/reviews_page_model.dart';
import 'package:sustainabowl_mobile/features/reviews/domain/entities/reviews_page_data.dart';
import 'package:sustainabowl_mobile/features/reviews/domain/repositories/reviews_repository.dart';
import 'package:sustainabowl_mobile/features/reviews/domain/usecases/get_reviews.dart';
import 'package:sustainabowl_mobile/features/reviews/presentation/providers/reviews_provider.dart';

import '../../fixtures/reviews_response.dart';

void main() {
  test('loads only the menu choices without a UUID', () async {
    final repository = _FakeReviewsRepository(
      result: ReviewsPageModel.fromJson(reviewsResponseJson),
    );
    final provider = ReviewsProvider(getReviews: GetReviews(repository));

    await provider.load(null);

    expect(provider.needsMenuUuid, isTrue);
    expect(provider.data, isNull);
    expect(provider.menus?.menus.single.name, 'Tempe Bowl');
    expect(repository.requestedMenuUuid, isNull);
  });

  test('loads review data and notifies listeners', () async {
    final repository = _FakeReviewsRepository(
      result: ReviewsPageModel.fromJson(reviewsResponseJson),
    );
    final provider = ReviewsProvider(getReviews: GetReviews(repository));
    var notifications = 0;
    provider.addListener(() => notifications++);

    await provider.load(' menu-uuid ');

    expect(repository.requestedMenuUuid, 'menu-uuid');
    expect(provider.data?.reviews.single.id, 42);
    expect(provider.isLoading, isFalse);
    expect(provider.errorMessage, isNull);
    expect(notifications, greaterThanOrEqualTo(2));
  });

  test(
    'retains filters and appends only new reviews from the next page',
    () async {
      final repository = _FakeReviewsRepository(
        result: ReviewsPageModel.fromJson(reviewsResponseJson),
      );
      final provider = ReviewsProvider(getReviews: GetReviews(repository));

      await provider.load('menu-uuid', newFilters: {'rating': '5'});
      await provider.loadMore('menu-uuid', 2);

      expect(repository.requestedPage, 2);
      expect(repository.requestedFilters, {'rating': '5'});
      expect(provider.data?.reviews.map((review) => review.id), [42]);
    },
  );

  test('exposes a request error for the page to render', () async {
    final provider = ReviewsProvider(
      getReviews: GetReviews(
        _FakeReviewsRepository(error: StateError('connection failed')),
      ),
    );

    await provider.load('menu-uuid');

    expect(provider.isLoading, isFalse);
    expect(provider.errorMessage, contains('connection failed'));
    expect(provider.data, isNull);
  });
}

class _FakeReviewsRepository implements ReviewsRepository {
  _FakeReviewsRepository({this.result, this.error});

  final ReviewsPageData? result;
  final Object? error;
  String? requestedMenuUuid;
  int? requestedPage;
  Map<String, String>? requestedFilters;

  @override
  Future<ReviewsPageData> getReviews(
    String menuUuid, {
    int page = 1,
    Map<String, String> filters = const {},
  }) async {
    requestedMenuUuid = menuUuid;
    requestedPage = page;
    requestedFilters = filters;
    if (error != null) throw error!;
    return result!;
  }

  @override
  Future<ReviewMenuPage> getMenus({int page = 1}) async => (
    menus: [(uuid: 'menu-uuid', name: 'Tempe Bowl', tenant: '')],
    next: null,
    previous: null,
  );

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnsupportedError(invocation.memberName.toString());
}
