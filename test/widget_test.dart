import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:sustainabowl_mobile/app.dart';
import 'package:sustainabowl_mobile/core/network/http_api_client.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('shows the SustainaBowl landing page', (tester) async {
    await tester.pumpWidget(const SustainaBowlApp());

    expect(find.text('SustainaBowl'), findsOneWidget);
  });

  testWidgets('bottom navigation reaches every module page', (tester) async {
    final client = HttpApiClient(
      client: MockClient((request) async {
        expect(request.url.path, '/api/v1/reviews/menus/');
        return http.Response('{"results":[],"next":null,"previous":null}', 200);
      }),
    );
    await tester.pumpWidget(SustainaBowlApp(httpClient: client));

    final cases = {
      'Accounts': 'Masuk ke SustainaBowl',
      'Catalog': 'Catalog module',
      'Orders': 'Orders module',
      'Map': 'Map module',
      'Reviews': 'Pilih menu',
    };

    for (final entry in cases.entries) {
      await tester.tap(find.text(entry.key));
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsOneWidget);
    }
  });
}
