import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sustainabowl_mobile/app.dart';
import 'package:sustainabowl_mobile/core/errors/app_failure.dart';
import 'package:sustainabowl_mobile/core/network/http_api_client.dart';
import 'package:sustainabowl_mobile/features/accounts/data/datasources/accounts_local_data_source.dart';
import 'package:sustainabowl_mobile/features/accounts/data/datasources/accounts_remote_data_source.dart';
import 'package:sustainabowl_mobile/features/accounts/data/repositories/accounts_repository_impl.dart';
import 'package:sustainabowl_mobile/features/accounts/domain/entities/account.dart';
import 'package:sustainabowl_mobile/features/accounts/presentation/providers/accounts_provider.dart';

const _base = 'https://accounts.example';
const _prefix = '/api/v1/accounts/';
const _customer = {
  'id': 7,
  'email': 'pelanggan@example.com',
  'account_type': 'customer',
  'first_name': 'Pelanggan',
  'last_name': '',
};
const _profile = {
  'full_name': 'Pelanggan',
  'email': 'pelanggan@example.com',
  'birth_date': null,
  'phone_number': '',
  'photo': '/media/pelanggan.webp',
  'allergies': [],
  'eco_points': 5,
  'co2_saved': '1.25',
};
const _diets = [
  {'code': 'vegetarian', 'label': 'Vegetarian', 'selected': false},
];
const _recommendations = {'recommendations': [], 'unsupported_diets': []};

http.Response _json(Object value, [int status = 200]) =>
    http.Response(jsonEncode(value), status);

AccountsRepositoryImpl _repository(
  Future<http.Response> Function(http.Request) handle,
) => AccountsRepositoryImpl(
  AccountsRemoteDataSource(
    HttpApiClient(client: MockClient(handle), baseUrl: _base),
  ),
  _storage(),
);

AccountsLocalDataSource _storage() => AccountsLocalDataSource(
  baseUrl: _base,
  storage: const FlutterSecureStorage(),
);

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test(
    'login persists the token, restore validates it, and logout revokes it',
    () async {
      final repository = _repository((request) async {
        switch (request.url.path) {
          case '${_prefix}login/':
            expect(request.headers['Authorization'], isNull);
            expect(jsonDecode(request.body), {
              'email': 'pelanggan@example.com',
              'password': 'kata-sandi',
            });
            return _json({'token': 'saved-token', 'user': _customer});
          case '${_prefix}me/':
            expect(request.headers['Authorization'], 'Token saved-token');
            return _json(_customer);
          case '${_prefix}logout/':
            expect(request.method, 'POST');
            expect(request.headers['Authorization'], 'Token saved-token');
            return http.Response('', 204);
        }
        fail('Unexpected request: ${request.url.path}');
      });
      final account = await repository.login(
        email: 'pelanggan@example.com',
        password: 'kata-sandi',
      );
      expect(account.role, AccountRole.customer);
      expect(await _storage().readToken(), 'saved-token');
      expect((await repository.restoreAccount())?.id, 7);
      expect(await repository.logout(), isTrue);
      expect(await _storage().readToken(), isNull);
    },
  );

  test(
    '401 clears the stored session while a network error preserves it',
    () async {
      await _storage().writeToken('saved-token');
      var offline = true;
      final accounts = AccountsProvider(
        _repository((request) async {
          if (offline) throw http.ClientException('offline');
          return _json({'detail': 'Invalid token.'}, 401);
        }),
      );
      addTearDown(accounts.dispose);
      await accounts.restore();
      expect(accounts.sessionError, isNotNull);
      expect(await _storage().readToken(), 'saved-token');
      offline = false;
      await accounts.restore();
      expect(accounts.sessionError, isNull);
      expect(accounts.signedIn, isFalse);
      expect(await _storage().readToken(), isNull);
    },
  );

  test(
    'customer PATCH sends optional fields and maps the DRF response',
    () async {
      await _storage().writeToken('saved-token');
      final repository = _repository((request) async {
        if (request.url.path == '${_prefix}me/') return _json(_customer);
        expect(request.url.path, '${_prefix}profile/');
        expect(request.method, 'PATCH');
        expect(request.headers['Authorization'], 'Token saved-token');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body, {
          'full_name': 'Pelanggan',
          'email': 'pelanggan@example.com',
          'birth_date': null,
          'phone_number': '',
        });
        return _json(_profile);
      });
      await repository.restoreAccount();
      final profile = await repository.updateCustomerProfile(
        fullName: 'Pelanggan',
        email: 'pelanggan@example.com',
        birthDate: null,
        phoneNumber: '',
      );
      expect(profile.photo, Uri.parse('$_base/media/pelanggan.webp'));
      expect(profile.eco.co2Saved, 1.25);
    },
  );

  test('DRF field errors are preserved', () async {
    final repository = _repository(
      (_) async => _json({
        'email': ['Email ini sudah digunakan.'],
      }, 400),
    );
    await expectLater(
      repository.registerCustomer(
        fullName: 'Pelanggan',
        email: 'pelanggan@example.com',
        password: 'kata-sandi',
        passwordConfirmation: 'kata-sandi',
      ),
      throwsA(
        isA<AppFailure>().having(
          (error) => error.fieldErrors['email'],
          'email',
          'Email ini sudah digunakan.',
        ),
      ),
    );
  });

  test(
    'tenant registration and multipart photo use tenant endpoints',
    () async {
      final repository = _repository((request) async {
        switch (request.url.path) {
          case '${_prefix}register/tenant/':
            expect(jsonDecode(request.body), {
              'full_name': 'Pemilik',
              'tenant_name': 'Warung',
              'email': 'tenant@example.com',
              'phone_number': '081234567890',
              'password': 'kata-sandi',
              'password2': 'kata-sandi',
            });
            return _json({
              'token': 'tenant-token',
              'user': {..._customer, 'account_type': 'tenant'},
            }, 201);
          case '${_prefix}tenant/photo/':
            expect(request.method, 'POST');
            expect(request.headers['Authorization'], 'Token tenant-token');
            expect(
              request.headers['Content-Type'],
              startsWith('multipart/form-data;'),
            );
            expect(request.body, contains('name="photo"; filename="foto.png"'));
            expect(request.body, contains('content-type: image/png'));
            return _json({'photo_url': '/media/foto.png'});
        }
        fail('Unexpected request: ${request.url.path}');
      });
      final tenant = await repository.registerTenant(
        fullName: 'Pemilik',
        tenantName: 'Warung',
        email: 'tenant@example.com',
        phoneNumber: '081234567890',
        password: 'kata-sandi',
        passwordConfirmation: 'kata-sandi',
      );
      expect(tenant.role, AccountRole.tenant);
      await repository.uploadPhoto(
        tenant.role,
        const AccountPhoto(
          name: 'foto.png',
          contentType: 'image/png',
          bytes: [0],
        ),
      );
    },
  );

  testWidgets(
    'customer registration enters the dashboard and routes to history',
    (tester) async {
      final repository = _repository((request) async {
        switch (request.url.path) {
          case '${_prefix}register/':
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body['password2'], 'kata-sandi');
            return _json({'token': 'saved-token', 'user': _customer}, 201);
          case '${_prefix}profile/':
            return _json({..._profile, 'photo': null});
          case '${_prefix}diets/':
            return _json(_diets);
          case '${_prefix}recommendations/':
            return _json(_recommendations);
          case '${_prefix}eco-points/history/':
          case '${_prefix}diet-activities/':
            return _json([]);
          case '${_prefix}logout/':
            return http.Response('', 204);
        }
        fail('Unexpected request: ${request.url.path}');
      });
      await tester.pumpWidget(SustainaBowlApp(accountsRepository: repository));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accounts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Daftar sebagai pelanggan'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Pelanggan');
      await tester.enterText(fields.at(1), 'pelanggan@example.com');
      await tester.enterText(fields.at(2), 'kata-sandi');
      await tester.enterText(fields.at(3), 'kata-sandi');
      await tester.ensureVisible(find.text('Daftar'));
      await tester.tap(find.text('Daftar'));
      await tester.pumpAndSettle();
      expect(find.text('5 poin'), findsOneWidget);
      await tester.ensureVisible(find.text('Lihat riwayat'));
      await tester.tap(find.text('Lihat riwayat'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada riwayat Eco Points.'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('5 poin'), findsOneWidget);
      await tester.tap(find.byTooltip('Keluar'));
      await tester.pumpAndSettle();
      expect(find.text('Masuk ke SustainaBowl'), findsOneWidget);
    },
  );
}
