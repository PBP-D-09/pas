import 'package:flutter/foundation.dart';

import '../../../../core/errors/app_failure.dart';
import '../../domain/entities/review.dart';
import '../../domain/entities/reviews_page_data.dart';
import '../../domain/usecases/get_reviews.dart';

class ReviewsProvider extends ChangeNotifier {
  ReviewsProvider({required this.getReviews});

  final GetReviews getReviews;

  ReviewsPageData? data;
  ReviewMenuPage? menus;
  String? errorMessage;
  bool isLoading = false;
  bool isSaving = false;
  bool needsMenuUuid = false;
  bool _disposed = false;
  int _request = 0;
  int _page = 1;
  bool _append = false;
  Map<String, String> filters = const {};

  Future<void> load(
    String? menuUuid, {
    int page = 1,
    Map<String, String>? newFilters,
    bool append = false,
  }) async {
    if (_disposed) return;
    final request = ++_request;
    final uuid = menuUuid?.trim();
    needsMenuUuid = uuid == null || uuid.isEmpty;
    _page = page;
    _append = append;
    filters = Map.unmodifiable(newFilters ?? filters);
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      if (uuid == null || uuid.isEmpty) {
        final result = await getReviews.repository.getMenus(page: page);
        if (request == _request && !_disposed) menus = result;
      } else {
        final result = await getReviews(uuid, page: page, filters: filters);
        if (request == _request && !_disposed) {
          final previous = data;
          data = !append || previous == null
              ? result
              : ReviewsPageData(
                  menu: result.menu,
                  summary: result.summary,
                  pagination: result.pagination,
                  reviews: {
                    for (final review in [
                      ...previous.reviews,
                      ...result.reviews,
                    ])
                      review.id: review,
                  }.values.toList(),
                );
        }
      }
    } catch (error) {
      if (request == _request && !_disposed) errorMessage = error.toString();
    } finally {
      if (request == _request && !_disposed) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> retry(String? menuUuid) =>
      load(menuUuid, page: _page, append: _append);

  Future<void> loadMore(String uuid, int page) =>
      load(uuid, page: page, append: true);

  Future<void> save(String uuid, ReviewDraft draft, {int? reviewId}) => _mutate(
    uuid,
    () => getReviews.repository.saveReview(uuid, draft, reviewId: reviewId),
  );

  Future<void> delete(String uuid, int reviewId) =>
      _mutate(uuid, () => getReviews.repository.deleteReview(reviewId));

  Future<void> helpful(String uuid, int reviewId) =>
      _mutate(uuid, () => getReviews.repository.toggleHelpful(reviewId));

  Future<void> _mutate(String uuid, Future<void> Function() action) async {
    if (_disposed || isSaving || isLoading) {
      throw const AppFailure('Tunggu hingga permintaan sebelumnya selesai.');
    }
    isSaving = true;
    notifyListeners();
    try {
      await action();
      await load(uuid);
    } finally {
      if (!_disposed) {
        isSaving = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
