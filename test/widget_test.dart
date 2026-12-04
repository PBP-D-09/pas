import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sustainabowl_mobile/app.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('shows the SustainaBowl landing page', (tester) async {
    await tester.pumpWidget(const SustainaBowlApp());

    expect(find.text('SustainaBowl'), findsOneWidget);
  });

  testWidgets('bottom navigation reaches every module page', (tester) async {
    await tester.pumpWidget(const SustainaBowlApp());

    final cases = {
      'Accounts': 'Masuk ke SustainaBowl',
      'Catalog': 'Catalog module',
      'Orders': 'Orders module',
      'Map': 'Map module',
      'Reviews': 'Pilih menu terlebih dahulu',
    };

    for (final entry in cases.entries) {
      await tester.tap(find.text(entry.key));
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsOneWidget);
    }
  });
}
