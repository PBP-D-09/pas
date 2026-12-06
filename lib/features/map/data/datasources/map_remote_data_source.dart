import 'package:latlong2/latlong.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/network/http_api_client.dart';
import '../../domain/entities/delivery_address.dart';
import '../../domain/entities/tenant_location.dart';
import '../models/delivery_address_model.dart';
import '../models/json_reader.dart';
import '../models/map_place_model.dart';
import '../models/tenant_location_model.dart';

/// Memanggil endpoint DRF modul map di `/api/v1/map/` pada web Django.
class MapRemoteDataSource {
  const MapRemoteDataSource({required this.apiClient, this.readToken});

  final HttpApiClient apiClient;
  final Future<String?> Function()? readToken;

  static const _base = '/api/v1/map';

  String _path(String path, [Map<String, String> query = const {}]) => Uri(
    path: '$_base/$path',
    queryParameters: query.isEmpty ? null : query,
  ).toString();

  Future<String?> _optionalToken() async {
    final token = await readToken?.call();
    return token == null || token.isEmpty ? null : token;
  }

  Future<String> _requiredToken() async {
    final token = await _optionalToken();
    if (token == null) {
      throw const AppFailure(
        'Masuk terlebih dahulu untuk melanjutkan.',
        statusCode: 401,
      );
    }
    return token;
  }

  Future<Object?> _authorized(
    String method,
    String path, {
    Map<String, Object?>? body,
  }) async => apiClient.request(
    method,
    path,
    token: await _requiredToken(),
    body: body,
  );

  // --- Peta tenan (publik) ---------------------------------------------

  Future<TenantMapResult> getTenants(TenantFilters filters) async {
    // Token opsional: jika ada, server ikut mengirim nomor telepon tenan.
    final json = await apiClient.request(
      'GET',
      _path('tenants/', filters.toQuery()),
      token: await _optionalToken(),
    );
    return TenantLocationModel.resultFromJson(json);
  }

  Future<TenantFilterOptions> getFilterOptions() async =>
      TenantLocationModel.optionsFromJson(
        await apiClient.request('GET', _path('tenants/filters/')),
      );

  // --- Nominatim lewat Django -------------------------------------------

  Future<List<MapPlaceModel>> searchPlaces(String query) async {
    final json = JsonReader.of(
      await _authorized('GET', _path('search/', {'q': query})),
      'pencarian alamat',
    );
    return json.list('results').map(MapPlaceModel.fromJson).toList();
  }

  Future<MapPlaceModel?> reverseGeocode(LatLng point) async {
    try {
      final json = JsonReader.of(
        await _authorized(
          'GET',
          _path('reverse/', {
            'lat': point.latitude.toStringAsFixed(6),
            'lng': point.longitude.toStringAsFixed(6),
          }),
        ),
        'pencarian alamat',
      );
      return MapPlaceModel.fromJson(json.json['result']);
    } on AppFailure catch (error) {
      if (error.statusCode == 404) return null;
      rethrow;
    }
  }

  // --- Alamat pengiriman -------------------------------------------------

  Future<List<DeliveryAddressModel>> getAddresses() async {
    final json = await _authorized('GET', _path('addresses/'));
    if (json is! List<Object?>) {
      throw const AppFailure('Respons alamat dari server tidak valid.');
    }
    return json.map(DeliveryAddressModel.fromJson).toList();
  }

  Future<DeliveryAddressModel> getAddress(int id) async =>
      DeliveryAddressModel.fromJson(
        await _authorized('GET', _path('addresses/$id/')),
      );

  Future<DeliveryAddressModel> saveAddress(
    DeliveryAddressDraft draft, {
    int? id,
  }) async => DeliveryAddressModel.fromJson(
    await _authorized(
      id == null ? 'POST' : 'PUT',
      _path(id == null ? 'addresses/' : 'addresses/$id/'),
      body: DeliveryAddressModel.draftToJson(draft),
    ),
  );

  Future<void> deleteAddress(int id) async {
    await _authorized('DELETE', _path('addresses/$id/'));
  }

  Future<DeliveryAddressModel> setDefaultAddress(int id) async =>
      DeliveryAddressModel.fromJson(
        await _authorized('POST', _path('addresses/$id/default/')),
      );

  // --- Lokasi usaha tenant -----------------------------------------------

  Future<TenantLocationModel?> getOwnTenantLocation() async {
    try {
      return TenantLocationModel.fromJson(
        await _authorized('GET', _path('tenant/location/')),
      );
    } on AppFailure catch (error) {
      if (error.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<TenantLocationModel> saveOwnTenantLocation(
    TenantLocationDraft draft,
  ) async => TenantLocationModel.fromJson(
    await _authorized(
      'PUT',
      _path('tenant/location/'),
      body: TenantLocationModel.draftToJson(draft),
    ),
  );

  Future<void> deleteOwnTenantLocation() async {
    await _authorized('DELETE', _path('tenant/location/'));
  }
}
