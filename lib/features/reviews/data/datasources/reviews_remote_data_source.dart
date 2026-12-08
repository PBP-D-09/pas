import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/http_api_client.dart';
import '../../domain/entities/review.dart';

class ReviewsRemoteDataSource {
  const ReviewsRemoteDataSource({required this.apiClient, this.readToken});

  final HttpApiClient apiClient;
  final Future<String?> Function()? readToken;

  static const _base = '/api/v1/reviews';

  String _menuPath(String menuUuid) =>
      '$_base/menus/${Uri.encodeComponent(menuUuid)}/';

  Future<Map<String, Object?>> getMenus(int page) async =>
      _object(await apiClient.get('$_base/menus/?page=$page'));

  Future<Map<String, Object?>> getMenuReviews(
    String menuUuid, {
    required int page,
    required Map<String, String> filters,
  }) async {
    final path = Uri(
      pathSegments: ['', 'api', 'v1', 'reviews', 'menus', menuUuid, ''],
      queryParameters: {...filters, if (page != 1) 'page': '$page'},
    );
    return _object(
      await apiClient.request(
        'GET',
        path.toString(),
        token: await readToken?.call(),
      ),
    );
  }

  Future<void> saveReview(
    String menuUuid,
    ReviewDraft draft, {
    int? reviewId,
  }) async {
    final method = reviewId == null ? 'POST' : 'PATCH';
    final path = reviewId == null ? _menuPath(menuUuid) : '$_base/$reviewId/';
    final token = await _requiredToken();
    final body = {
      'food_rating': draft.foodRating,
      'packaging_rating': draft.packagingRating,
      'text': draft.text,
      if (draft.removePhoto) 'remove_photo': true,
    };
    final photo = draft.photo;
    if (photo == null) {
      await apiClient.request(method, path, token: token, body: body);
      return;
    }
    await apiClient.upload(
      path,
      token: token,
      method: method,
      fields: body.map((key, value) => MapEntry(key, value.toString())),
      field: 'photo',
      filename: photo.name,
      contentType: photo.contentType,
      bytes: photo.bytes,
    );
  }

  Future<void> deleteReview(int reviewId) async {
    await apiClient.request(
      'DELETE',
      '$_base/$reviewId/',
      token: await _requiredToken(),
    );
  }

  Future<void> toggleHelpful(int reviewId) async {
    await apiClient.request(
      'POST',
      '$_base/$reviewId/helpful/',
      token: await _requiredToken(),
    );
  }

  Future<String> _requiredToken() async {
    final token = await readToken?.call();
    if (token == null || token.isEmpty) {
      throw const AppFailure(
        'Masuk kembali untuk melanjutkan.',
        statusCode: 401,
      );
    }
    return token;
  }

  Map<String, Object?> _object(Object? value) {
    if (value is Map<String, Object?>) return value;
    throw const AppFailure('Respons Reviews dari server tidak valid.');
  }
}
