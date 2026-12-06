import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:sustainabowl_mobile/core/errors/app_failure.dart';
import 'package:sustainabowl_mobile/core/network/http_api_client.dart';
import 'package:sustainabowl_mobile/features/map/data/datasources/map_remote_data_source.dart';
import 'package:sustainabowl_mobile/features/map/domain/entities/delivery_address.dart';
import 'package:sustainabowl_mobile/features/map/domain/entities/tenant_location.dart';

const tenantJson = {
  'id': 7,
  'tenant_id': 3,
  'name': 'Green Bowl',
  'address': 'Jl. HOS Cokroaminoto No. 24',
  'district': 'Menteng',
  'city': 'Jakarta Pusat',
  'category': 'healthy-bowl',
  'category_label': 'Healthy bowl',
  'latitude': -6.1968,
  'longitude': 106.8319,
  'opening_time': '08:00',
  'closing_time': '21:00',
  'is_open_now': true,
  'delivery_radius_km': 3.0,
  'distance_km': 2.4,
  'photo_url': '',
};

const addressJson = {
  'id': 5,
  'label': 'Kos',
  'recipient_name': 'Awiddy',
  'phone_number': '081234567890',
  'address': 'Jl. Kukusan',
  'landmark': '',
  'courier_note': 'Telepon dulu',
  'latitude': -6.3621,
  'longitude': 106.8264,
  'is_default': true,
  'updated_at': '2026-12-06T10:00:00+07:00',
};

typedef Handler = http.Response Function(http.Request request);

MapRemoteDataSource source(Handler handler, {String? token = 'abc'}) =>
    MapRemoteDataSource(
      apiClient: HttpApiClient(
        client: MockClient((request) async => handler(request)),
      ),
      readToken: () async => token,
    );

http.Response json(Object? body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

void main() {
  test(
    'getTenants sends filters, optional token, and parses numbers',
    () async {
      late http.Request sent;
      final data = source((request) {
        sent = request;
        return json({
          'count': 1,
          'center': {'latitude': -6.3, 'longitude': 106.8},
          'results': [
            {...tenantJson, 'phone_number': '0812'},
          ],
        });
      });

      final result = await data.getTenants(
        const TenantFilters(
          query: ' bowl ',
          city: 'Depok',
          openNow: true,
          radiusKm: 5,
          center: LatLng(-6.3, 106.8),
        ),
      );

      expect(sent.url.path, '/api/v1/map/tenants/');
      expect(sent.url.queryParameters, {
        'q': 'bowl',
        'city': 'Depok',
        'open_now': 'true',
        'radius': '5',
        'lat': '-6.300000',
        'lng': '106.800000',
      });
      expect(sent.headers['Authorization'], 'Token abc');
      final tenant = result.tenants.single;
      expect(tenant.name, 'Green Bowl');
      expect(tenant.point, const LatLng(-6.1968, 106.8319));
      expect(tenant.deliveryRadiusKm, 3.0);
      expect(tenant.phoneNumber, '0812');
      expect(tenant.area, 'Menteng, Jakarta Pusat');
    },
  );

  test('guest tenant list has no token and no phone number', () async {
    late http.Request sent;
    final data = source((request) {
      sent = request;
      return json({
        'count': 1,
        'center': {'latitude': -6.1, 'longitude': 106.8},
        'results': [tenantJson],
      });
    }, token: null);

    final result = await data.getTenants(const TenantFilters());

    expect(sent.headers.containsKey('Authorization'), isFalse);
    expect(sent.url.hasQuery, isFalse);
    expect(result.tenants.single.phoneNumber, isNull);
  });

  test('invalid tenant JSON becomes an AppFailure', () async {
    final data = source(
      (_) => json({
        'center': {'latitude': -6.1, 'longitude': 106.8},
        'results': [
          {...tenantJson, 'latitude': '-6.19'},
        ],
      }),
    );

    expect(data.getTenants(const TenantFilters()), throwsA(isA<AppFailure>()));
  });

  test('filter options are parsed', () async {
    final data = source(
      (_) => json({
        'cities': ['Depok'],
        'categories': [
          {'value': 'salad', 'label': 'Salad & wraps'},
        ],
        'radius_km': [1, 3],
      }),
    );

    final options = await data.getFilterOptions();

    expect(options.cities, ['Depok']);
    expect(options.labelFor('salad'), 'Salad & wraps');
    expect(options.radiusKm, [1, 3]);
  });

  test(
    'address endpoints need a token and never call the server without one',
    () async {
      var called = false;
      final data = source((_) {
        called = true;
        return json([]);
      }, token: null);

      await expectLater(
        data.getAddresses(),
        throwsA(
          isA<AppFailure>().having((e) => e.statusCode, 'statusCode', 401),
        ),
      );
      expect(called, isFalse);
    },
  );

  test('saveAddress posts new addresses and puts existing ones', () async {
    final requests = <http.Request>[];
    final data = source((request) {
      requests.add(request);
      return json(addressJson, request.method == 'POST' ? 201 : 200);
    });
    const draft = DeliveryAddressDraft(
      label: 'Kos',
      recipientName: 'Awiddy',
      phoneNumber: '081234567890',
      address: 'Jl. Kukusan',
      landmark: '',
      courierNote: 'Telepon dulu',
      point: LatLng(-6.3621, 106.8264),
      isDefault: true,
    );

    final created = await data.saveAddress(draft);
    await data.saveAddress(draft, id: 5);

    expect(requests[0].method, 'POST');
    expect(requests[0].url.path, '/api/v1/map/addresses/');
    expect(jsonDecode(requests[0].body), {
      'label': 'Kos',
      'recipient_name': 'Awiddy',
      'phone_number': '081234567890',
      'address': 'Jl. Kukusan',
      'landmark': '',
      'courier_note': 'Telepon dulu',
      'latitude': -6.3621,
      'longitude': 106.8264,
      'is_default': true,
    });
    expect(requests[1].method, 'PUT');
    expect(requests[1].url.path, '/api/v1/map/addresses/5/');
    expect(created.isDefault, isTrue);
    expect(created.courierNote, 'Telepon dulu');
  });

  test('server field errors are kept for the form', () async {
    final data = source(
      (_) => json({
        'label': ['Label alamat wajib diisi.'],
      }, 400),
    );

    await expectLater(
      data.saveAddress(
        const DeliveryAddressDraft(
          label: '',
          recipientName: 'A',
          phoneNumber: '08123456789',
          address: 'Jl. A',
          landmark: '',
          courierNote: '',
          point: LatLng(0, 0),
          isDefault: false,
        ),
      ),
      throwsA(
        isA<AppFailure>().having(
          (e) => e.fieldErrors['label'],
          'label error',
          'Label alamat wajib diisi.',
        ),
      ),
    );
  });

  test(
    '404 on reverse geocode and tenant location means "nothing yet"',
    () async {
      final data = source((_) => json({'detail': 'Tidak ditemukan.'}, 404));

      expect(await data.reverseGeocode(const LatLng(-6.2, 106.8)), isNull);
      expect(await data.getOwnTenantLocation(), isNull);
    },
  );

  test('other errors on tenant location are not hidden', () async {
    final data = source(
      (_) => json({'detail': 'Endpoint ini khusus akun tenant.'}, 403),
    );

    expect(data.getOwnTenantLocation(), throwsA(isA<AppFailure>()));
  });

  test('search places sends the query to the Django proxy', () async {
    late http.Request sent;
    final data = source((request) {
      sent = request;
      return json({
        'query': 'margonda',
        'results': [
          {
            'display_name': 'Jl. Margonda Raya, Depok',
            'name': 'Margonda',
            'latitude': -6.37,
            'longitude': 106.83,
            'type': 'road',
          },
        ],
      });
    });

    final places = await data.searchPlaces('margonda');

    expect(sent.url.path, '/api/v1/map/search/');
    expect(sent.url.queryParameters['q'], 'margonda');
    expect(places.single.displayName, 'Jl. Margonda Raya, Depok');
  });

  test('tenant location is saved with PUT and HH:mm times', () async {
    late http.Request sent;
    final data = source((request) {
      sent = request;
      return json(tenantJson, 201);
    });

    await data.saveOwnTenantLocation(
      const TenantLocationDraft(
        address: 'Jl. Kenari',
        district: '',
        city: 'Jakarta Pusat',
        category: 'salad',
        openingTime: '09:00',
        closingTime: '20:30',
        deliveryRadiusKm: 4.5,
        point: LatLng(-6.195, 106.85),
      ),
    );

    expect(sent.method, 'PUT');
    expect(sent.url.path, '/api/v1/map/tenant/location/');
    final body = jsonDecode(sent.body) as Map<String, Object?>;
    expect(body['opening_time'], '09:00');
    expect(body['closing_time'], '20:30');
    expect(body['delivery_radius_km'], 4.5);
  });
}
