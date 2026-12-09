import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:sustainabowl_mobile/app.dart';
import 'package:sustainabowl_mobile/core/network/http_api_client.dart';
import 'package:sustainabowl_mobile/features/map/presentation/widgets/map_widgets.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    // Jangan unduh tile OpenStreetMap saat tes.
    OsmMap.showTiles = false;
  });

  testWidgets('Home stays usable on a narrow screen with large text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final client = HttpApiClient(
      client: MockClient((request) async {
        fail('Unexpected request from Home to ${request.url.path}');
      }),
    );
    await tester.pumpWidget(SustainaBowlApp(httpClient: client));
    await tester.pumpAndSettle();

    expect(find.text('SustainaBowl'), findsOneWidget);
    expect(find.byType(Card), findsNWidgets(3));
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<AssetImage>());

    for (final label in [
      'Jelajahi katalog',
      'Temukan tenan',
      'Preferensi diet',
      'Pilihan kemasan',
      'Informasi alergen',
    ]) {
      final text = find.text(label);
      await tester.ensureVisible(text);
      expect(text.hitTestable(), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home actions open Catalog and Map for a guest', (tester) async {
    await tester.pumpWidget(SustainaBowlApp(httpClient: _moduleClient()));
    await tester.pumpAndSettle();

    final catalogButton = find.text('Jelajahi katalog');
    await tester.ensureVisible(catalogButton);
    await tester.tap(catalogButton);
    await tester.pumpAndSettle();
    expect(find.text('Explore Restaurants'), findsOneWidget);
    final navigation = find.byType(BottomNavigationBar);
    expect(tester.widget<BottomNavigationBar>(navigation).currentIndex, 1);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    final mapButton = find.text('Temukan tenan');
    await tester.ensureVisible(mapButton);
    await tester.tap(mapButton);
    await tester.pumpAndSettle();
    expect(find.text('Peta Tenan'), findsOneWidget);
    expect(tester.widget<BottomNavigationBar>(navigation).currentIndex, 3);
  });

  testWidgets('bottom navigation reaches every module page', (tester) async {
    await tester.pumpWidget(SustainaBowlApp(httpClient: _moduleClient()));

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

HttpApiClient _moduleClient() => HttpApiClient(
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
