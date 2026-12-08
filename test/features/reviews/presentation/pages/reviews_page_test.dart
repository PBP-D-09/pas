import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sustainabowl_mobile/app.dart';
import 'package:sustainabowl_mobile/core/network/http_api_client.dart';
import 'package:sustainabowl_mobile/features/reviews/domain/entities/review.dart';
import 'package:sustainabowl_mobile/features/reviews/presentation/widgets/review_form.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sustainabowl_mobile/features/reviews/data/models/reviews_page_model.dart';
import 'package:sustainabowl_mobile/features/reviews/domain/entities/reviews_page_data.dart';
import 'package:sustainabowl_mobile/features/reviews/domain/repositories/reviews_repository.dart';
import 'package:sustainabowl_mobile/features/reviews/domain/usecases/get_reviews.dart';
import 'package:sustainabowl_mobile/features/reviews/presentation/pages/reviews_page.dart';
import 'package:sustainabowl_mobile/features/reviews/presentation/providers/reviews_provider.dart';

import '../../fixtures/reviews_response.dart';

void main() {
  testWidgets('Reviews tab opens a real menu UUID from the API response', (
    tester,
  ) async {
    const uuid = '550e8400-e29b-41d4-a716-446655440000';
    final paths = <String>[];
    final client = HttpApiClient(
      client: MockClient((request) async {
        paths.add(request.url.path);
        if (request.url.path == '/api/v1/reviews/menus/') {
          return http.Response(
            jsonEncode({
              'next': null,
              'previous': null,
              'results': [
                {'uuid': uuid, 'name': 'Menu dari Django', 'tenant': 'Dapur'},
              ],
            }),
            200,
          );
        }
        expect(request.url.path, '/api/v1/reviews/menus/$uuid/');
        expect(request.headers['Authorization'], isNull);
        return http.Response(jsonEncode(reviewsResponseJson), 200);
      }),
    );
    await tester.pumpWidget(SustainaBowlApp(httpClient: client));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reviews'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Menu dari Django'));
    await tester.pumpAndSettle();

    expect(paths, ['/api/v1/reviews/menus/', '/api/v1/reviews/menus/$uuid/']);
    expect(find.text('Customer Reviews'), findsOneWidget);
    expect(find.text('Masuk untuk menulis review'), findsOneWidget);
    expect(find.text('Tulis review'), findsNothing);
  });

  testWidgets(
    'form requires both ratings and text, retains input after failure',
    (tester) async {
      final drafts = <ReviewDraft>[];
      await tester.binding.setSurfaceSize(const Size(380, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => FilledButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => ReviewForm(
                    onSave: (draft) async {
                      drafts.add(draft);
                      if (drafts.length == 1) {
                        throw StateError('Coba kirim kembali');
                      }
                    },
                  ),
                ),
                child: const Text('Buka form'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka form'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih rating 1–5.'), findsNWidgets(2));
      expect(find.text('Isi review wajib diisi.'), findsOneWidget);
      expect(drafts, isEmpty);

      await tester.tap(find.byType(DropdownButtonFormField<int>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('5 / 5').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<int>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('3 / 5').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '  Segar dan enak  ');
      await tester.pump();
      expect(find.text('Pilih rating 1–5.'), findsNothing);
      expect(find.text('Isi review wajib diisi.'), findsNothing);
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Coba kirim kembali'), findsOneWidget);
      expect(drafts.single.foodRating, 5);
      expect(drafts.single.packagingRating, 3);
      expect(drafts.single.text, 'Segar dan enak');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(drafts, hasLength(2));
      expect(find.byType(ReviewForm), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('shows loading while the request is pending', (tester) async {
    final completer = Completer<ReviewsPageData>();
    final provider = ReviewsProvider(
      getReviews: GetReviews(_FakeReviewsRepository(() => completer.future)),
    );
    final request = provider.load('menu-uuid');

    await tester.pumpWidget(
      MaterialApp(
        home: ReviewsPage(menuUuid: 'menu-uuid', provider: provider),
      ),
    );
    expect(find.text('Memuat reviews...'), findsOneWidget);

    completer.complete(ReviewsPageModel.fromJson(reviewsResponseJson));
    await request;
    await tester.pumpAndSettle();
  });

  testWidgets('shows an error and retry action when the request fails', (
    tester,
  ) async {
    var attempts = 0;
    final provider = ReviewsProvider(
      getReviews: GetReviews(
        _FakeReviewsRepository(() async {
          if (attempts++ == 0) throw StateError('connection failed');
          return ReviewsPageModel.fromJson(reviewsResponseJson);
        }),
      ),
    );
    await provider.load('menu-uuid');

    await tester.pumpWidget(
      MaterialApp(
        home: ReviewsPage(menuUuid: 'menu-uuid', provider: provider),
      ),
    );

    expect(find.text('Reviews tidak dapat dimuat'), findsOneWidget);
    expect(find.textContaining('connection failed'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Customer Reviews'), findsOneWidget);
  });

  testWidgets('shows an empty state for a successful empty response', (
    tester,
  ) async {
    final emptyJson = <String, Object?>{
      ...reviewsResponseJson,
      'summary': {
        'total': 0,
        'food_average': null,
        'packaging_average': null,
        'overall_average': null,
        'distribution': <Object?>[],
      },
      'pagination': {
        'count': 0,
        'page': 1,
        'page_size': 4,
        'total_pages': 1,
        'next': null,
        'previous': null,
      },
      'results': <Object?>[],
    };
    final provider = ReviewsProvider(
      getReviews: GetReviews(
        _FakeReviewsRepository(
          () async => ReviewsPageModel.fromJson(emptyJson),
        ),
      ),
    );
    await provider.load('menu-uuid');

    await tester.pumpWidget(
      MaterialApp(
        home: ReviewsPage(menuUuid: 'menu-uuid', provider: provider),
      ),
    );

    expect(find.text('Belum ada review'), findsOneWidget);
  });

  testWidgets('renders reviewer, ratings, text, photo and helpful count', (
    tester,
  ) async {
    final provider = ReviewsProvider(
      getReviews: GetReviews(
        _FakeReviewsRepository(
          () async => ReviewsPageModel.fromJson(reviewsResponseJson),
        ),
      ),
    );
    await provider.load('menu-uuid');

    await tester.pumpWidget(
      MaterialApp(
        home: ReviewsPage(menuUuid: 'menu-uuid', provider: provider),
      ),
    );
    await tester.pump();

    expect(find.text('Ayu Pratama'), findsOneWidget);
    expect(
      find.text('The meal was fresh and the packaging stayed intact.'),
      findsOneWidget,
    );
    expect(find.text('Food taste'), findsWidgets);
    expect(find.text('Sustainable packaging'), findsWidgets);
    expect(find.text('3 merasa review ini membantu'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });
}

class _FakeReviewsRepository implements ReviewsRepository {
  _FakeReviewsRepository(this.loadReviews);

  final Future<ReviewsPageData> Function() loadReviews;

  @override
  Future<ReviewsPageData> getReviews(
    String menuUuid, {
    int page = 1,
    Map<String, String> filters = const {},
  }) => loadReviews();

  @override
  Never noSuchMethod(Invocation invocation) =>
      throw UnsupportedError(invocation.memberName.toString());
}
