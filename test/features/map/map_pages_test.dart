import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sustainabowl_mobile/core/errors/app_failure.dart';
import 'package:sustainabowl_mobile/features/accounts/domain/entities/account.dart';
import 'package:sustainabowl_mobile/features/accounts/domain/repositories/accounts_repository.dart';
import 'package:sustainabowl_mobile/features/accounts/presentation/providers/accounts_provider.dart';
import 'package:sustainabowl_mobile/features/map/presentation/pages/address_form_page.dart';
import 'package:sustainabowl_mobile/features/map/presentation/pages/addresses_page.dart';
import 'package:sustainabowl_mobile/features/map/presentation/pages/map_page.dart';
import 'package:sustainabowl_mobile/features/map/presentation/pages/tenant_location_page.dart';
import 'package:sustainabowl_mobile/features/map/presentation/widgets/map_widgets.dart';

import 'fake_map_repository.dart';

class _UnusedAccountsRepository implements AccountsRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

AccountsProvider signedIn(AccountRole? role) {
  final provider = AccountsProvider(_UnusedAccountsRepository())
    ..restoring = false;
  if (role != null) {
    provider.account = Account(
      id: 1,
      email: 'awiddy@example.com',
      role: role,
      firstName: 'Awiddy',
      lastName: 'Munaya',
    );
  }
  return provider;
}

/// Membungkus halaman dengan router supaya `context.push`/`pop` berfungsi.
Future<void> pumpPage(
  WidgetTester tester,
  Widget page, {
  AccountRole? role,
}) async {
  await tester.binding.setSurfaceSize(const Size(420, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(
        path: '/home',
        builder: (context, _) => Scaffold(
          body: TextButton(
            onPressed: () => context.push('/page'),
            child: const Text('buka'),
          ),
        ),
      ),
      GoRoute(path: '/page', builder: (_, _) => page),
      GoRoute(
        path: '/map/addresses/new',
        builder: (_, _) => const Text('form alamat baru'),
      ),
    ],
  );
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: signedIn(role),
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.tap(find.text('buka'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => OsmMap.showTiles = false);
  tearDown(() => OsmMap.showTiles = true);

  testWidgets('guests see tenants from the API and no address button', (
    tester,
  ) async {
    await pumpPage(tester, MapPage(repository: FakeMapRepository()));

    expect(find.text('Peta Tenan'), findsOneWidget);
    expect(find.text('2 tenan ditemukan'), findsOneWidget);
    expect(find.text('Green Bowl'), findsOneWidget);
    expect(find.text('Alamat saya'), findsNothing);

    await tester.tap(find.text('Green Bowl'));
    await tester.pumpAndSettle();
    expect(
      find.text('Masuk di tab Accounts untuk melihat nomor telepon tenan.'),
      findsOneWidget,
    );
  });

  testWidgets('customers can sort by their main address', (tester) async {
    final repository = FakeMapRepository()..addresses = [address()];
    await pumpPage(
      tester,
      MapPage(repository: repository),
      role: AccountRole.customer,
    );

    expect(find.text('Alamat saya'), findsOneWidget);
    await tester.tap(find.text('Dekat Rumah'));
    await tester.pumpAndSettle();

    expect(repository.tenantQueries.last.center, address().point);
  });

  testWidgets('filter sheet sends the chosen filters', (tester) async {
    final repository = FakeMapRepository();
    await pumpPage(tester, MapPage(repository: repository));

    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5 km'));
    await tester.tap(find.text('Hanya yang buka sekarang'));
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();

    expect(repository.tenantQueries.last.toQuery(), {
      'open_now': 'true',
      'radius': '5',
    });
    expect(find.text('Buka sekarang'), findsOneWidget);
  });

  testWidgets('tenant accounts get the business location button', (
    tester,
  ) async {
    await pumpPage(
      tester,
      MapPage(repository: FakeMapRepository()),
      role: AccountRole.tenant,
    );

    expect(find.text('Lokasi usaha'), findsOneWidget);
    expect(find.text('Alamat saya'), findsNothing);
  });

  testWidgets('address list is only for customers', (tester) async {
    await pumpPage(tester, AddressesPage(repository: FakeMapRepository()));

    expect(
      find.text('Masuk sebagai pelanggan untuk mengelola alamat pengiriman.'),
      findsOneWidget,
    );
  });

  testWidgets('customers can delete an address after confirming', (
    tester,
  ) async {
    final repository = FakeMapRepository()
      ..addresses = [address(), address(id: 2, label: 'Kantor', main: false)];
    await pumpPage(
      tester,
      AddressesPage(repository: repository),
      role: AccountRole.customer,
    );

    expect(find.text('Utama'), findsOneWidget);
    await tester.tap(find.text('Hapus').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(repository.addresses.map((item) => item.id), [1]);
    expect(find.text('Kantor'), findsNothing);
  });

  testWidgets('address form rejects blank fields and a missing pin', (
    tester,
  ) async {
    final repository = FakeMapRepository();
    await pumpPage(
      tester,
      AddressFormPage(repository: repository),
      role: AccountRole.customer,
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Label alamat'),
      '   ',
    );
    await tester.ensureVisible(find.text('Simpan alamat'));
    await tester.tap(find.text('Simpan alamat'));
    await tester.pumpAndSettle();

    expect(find.text('Label alamat wajib diisi.'), findsOneWidget);
    expect(find.text('Nama penerima wajib diisi.'), findsOneWidget);
    expect(
      find.text('Pilih titik lokasi di peta atau lewat pencarian.'),
      findsOneWidget,
    );
    expect(repository.savedAddresses, isEmpty);
  });

  testWidgets('address search fills the pin and address, then saves', (
    tester,
  ) async {
    final repository = FakeMapRepository();
    await pumpPage(
      tester,
      AddressFormPage(repository: repository),
      role: AccountRole.customer,
    );

    await tester.enterText(
      find.widgetWithText(TextField, 'Cari alamat'),
      'margonda',
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Margonda'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Label alamat'),
      'Kos',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama penerima'),
      'Awiddy',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nomor telepon penerima'),
      'abc',
    );
    await tester.ensureVisible(find.text('Simpan alamat'));
    await tester.tap(find.text('Simpan alamat'));
    await tester.pumpAndSettle();
    expect(
      find.text('Masukkan nomor telepon yang valid (minimal 8 angka).'),
      findsOneWidget,
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nomor telepon penerima'),
      '0812 3456 7890',
    );
    await tester.tap(find.text('Simpan alamat'));
    await tester.pumpAndSettle();

    final (draft, id) = repository.savedAddresses.single;
    expect(id, isNull);
    expect(draft.label, 'Kos');
    expect(draft.address, 'Jl. Margonda Raya, Depok');
    expect(draft.point, const LatLng(-6.37, 106.83));
    expect(find.text('buka'), findsOneWidget, reason: 'form closes on save');
  });

  testWidgets('server field errors appear under the matching field', (
    tester,
  ) async {
    final repository = FakeMapRepository()
      ..addresses = [address()]
      ..saveFailure = const AppFailure(
        'Periksa kembali isian formulir.',
        statusCode: 400,
        fieldErrors: {'label': 'Label sudah dipakai.'},
      );
    await pumpPage(
      tester,
      AddressFormPage(repository: repository, addressId: 1),
      role: AccountRole.customer,
    );

    expect(find.text('Ubah Alamat'), findsOneWidget);
    await tester.ensureVisible(find.text('Simpan alamat'));
    await tester.tap(find.text('Simpan alamat'));
    await tester.pumpAndSettle();

    expect(find.text('Label sudah dipakai.'), findsOneWidget);
  });

  testWidgets('tenant without a location can save one', (tester) async {
    final repository = FakeMapRepository();
    await pumpPage(
      tester,
      TenantLocationPage(repository: repository),
      role: AccountRole.tenant,
    );

    expect(find.text('Lokasi usaha belum diatur'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Cari alamat'),
      'margonda',
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Margonda'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Kota'), 'Depok');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Radius pengiriman (km)'),
      '60',
    );
    await tester.ensureVisible(find.text('Simpan lokasi usaha'));
    await tester.tap(find.text('Simpan lokasi usaha'));
    await tester.pumpAndSettle();
    expect(find.text('Radius harus antara 0,5 dan 50 km.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Radius pengiriman (km)'),
      '4,5',
    );
    await tester.tap(find.text('Simpan lokasi usaha'));
    await tester.pumpAndSettle();

    final draft = repository.savedLocations.single;
    expect(draft.city, 'Depok');
    expect(draft.address, 'Margonda');
    expect(draft.deliveryRadiusKm, 4.5);
    expect(draft.openingTime, '08:00');
    expect(find.text('Usaha Saya tampil di peta'), findsOneWidget);
  });
}
