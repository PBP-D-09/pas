import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:sustainabowl_mobile/app.dart';
import 'package:sustainabowl_mobile/core/network/http_api_client.dart';
import 'package:sustainabowl_mobile/features/map/presentation/widgets/map_widgets.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    // Jangan unduh tile OpenStreetMap saat tes.
    OsmMap.showTiles = false;
  });

  testWidgets('shows the SustainaBowl landing page', (tester) async {
    await tester.pumpWidget(const SustainaBowlApp());

    expect(find.text('SustainaBowl'), findsOneWidget);
  });

  testWidgets('bottom navigation reaches every module page', (tester) async {
    final client = HttpApiClient(
      client: MockClient((request) async {
        return switch (request.url.path) {
          '/api/v1/catalog/tenant/' => http.Response('[]', 200),
          '/api/v1/reviews/menus/' => http.Response(
            '{"results":[],"next":null,"previous":null}',
            200,
          ),
          '/api/v1/map/tenants/' => http.Response(
            '{"count":0,"center":{"latitude":-6.175392,'
            '"longitude":106.827153},"results":[]}',
            200,
          ),
          '/api/v1/map/tenants/filters/' => http.Response(
            '{"cities":[],"categories":[],"radius_km":[1,3,5,10]}',
            200,
          ),
          final path => fail('Unexpected request to $path'),
        };
      }),
    );
    await tester.pumpWidget(SustainaBowlApp(httpClient: client));

    final cases = {
      'Accounts': 'Masuk ke SustainaBowl',
      'Catalog': 'Explore Restaurants',
      'Orders': 'Log in to see your orders',
      'Map': 'Peta Tenan',
      'Reviews': 'Pilih menu',
    };

    for (final entry in cases.entries) {
      await tester.tap(find.text(entry.key));
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsOneWidget);
    }
  });
}
