import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sustainabowl_mobile/core/errors/app_failure.dart';
import 'package:sustainabowl_mobile/core/network/http_api_client.dart';
import 'package:sustainabowl_mobile/features/reviews/data/datasources/reviews_remote_data_source.dart';
import 'package:sustainabowl_mobile/features/reviews/data/models/reviews_page_model.dart';
import 'package:sustainabowl_mobile/features/reviews/data/repositories/reviews_repository_impl.dart';
import 'package:sustainabowl_mobile/features/reviews/domain/entities/review.dart';

import '../../fixtures/reviews_response.dart';

const _uuid = '550e8400-e29b-41d4-a716-446655440000';
const _draft = ReviewDraft(foodRating: 5, packagingRating: 3, text: 'Enak!');

ReviewsRepositoryImpl _repository(
  http.Client client, {
  Future<String?> Function()? readToken,
}) => ReviewsRepositoryImpl(
  remoteDataSource: ReviewsRemoteDataSource(
    apiClient: HttpApiClient(client: client),
    readToken: readToken,
  ),
);

void main() {
  test('passes UUID, token, filters and page and maps the response', () async {
    final repository = _repository(
      MockClient((request) async {
        expect(request.url.path, '/api/v1/reviews/menus/$_uuid/');
        expect(request.url.queryParameters, {'rating': '5', 'page': '2'});
        expect(request.headers['Authorization'], 'Token session-token');
        return http.Response(jsonEncode(reviewsResponseJson), 200);
      }),
      readToken: () async => 'session-token',
    );

    final result = await repository.getReviews(
      _uuid,
      page: 2,
      filters: {'rating': '5'},
    );

    expect(result, isA<ReviewsPageModel>());
    expect(result.reviews.single.author.displayName, 'Ayu Pratama');
  });

  test('creates, edits, votes and deletes using the DRF contract', () async {
    final requests = <http.Request>[];
    final repository = _repository(
      MockClient((request) async {
        requests.add(request);
        expect(request.headers['Authorization'], 'Token session-token');
        return http.Response('', request.method == 'POST' ? 201 : 204);
      }),
      readToken: () async => 'session-token',
    );

    await repository.saveReview(_uuid, _draft);
    await repository.saveReview(
      _uuid,
      const ReviewDraft(
        foodRating: 4,
        packagingRating: 2,
        text: 'Revisi',
        removePhoto: true,
      ),
      reviewId: 42,
    );
    await repository.toggleHelpful(42);
    await repository.deleteReview(42);

    expect(requests.map((r) => '${r.method} ${r.url.path}'), [
      'POST /api/v1/reviews/menus/$_uuid/',
      'PATCH /api/v1/reviews/42/',
      'POST /api/v1/reviews/42/helpful/',
      'DELETE /api/v1/reviews/42/',
    ]);
    expect(jsonDecode(requests.first.body), {
      'food_rating': 5,
      'packaging_rating': 3,
      'text': 'Enak!',
    });
    expect(jsonDecode(requests[1].body)['remove_photo'], isTrue);
  });

  test('uploads review photo and form fields together on PATCH', () async {
    final repository = _repository(
      MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(request.url.path, '/api/v1/reviews/42/');
        expect(
          request.headers['content-type'],
          startsWith('multipart/form-data;'),
        );
        expect(request.body, contains('name="packaging_rating"'));
        expect(request.body, contains('filename="bowl.png"'));
        expect(request.body, contains('image/png'));
        return http.Response('{}', 200);
      }),
      readToken: () async => 'session-token',
    );

    await repository.saveReview(
      _uuid,
      const ReviewDraft(
        foodRating: 4,
        packagingRating: 2,
        text: 'Revisi',
        photo: (name: 'bowl.png', contentType: 'image/png', bytes: [65, 66]),
      ),
      reviewId: 42,
    );
  });

  test('guest writes fail and server validation reaches the caller', () async {
    final guest = _repository(
      MockClient((_) async => throw StateError('unexpected HTTP')),
    );
    await expectLater(
      guest.saveReview(_uuid, _draft),
      throwsA(isA<AppFailure>().having((e) => e.statusCode, 'status', 401)),
    );

    final customer = _repository(
      MockClient(
        (_) async =>
            http.Response('{"food_rating":["Rating tidak valid."]}', 400),
      ),
      readToken: () async => 'session-token',
    );
    await expectLater(
      customer.saveReview(_uuid, _draft),
      throwsA(
        isA<AppFailure>()
            .having((e) => e.statusCode, 'status', 400)
            .having(
              (e) => e.fieldErrors['food_rating'],
              'food rating',
              'Rating tidak valid.',
            ),
      ),
    );
  });
}
