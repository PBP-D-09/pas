import 'package:latlong2/latlong.dart';

import '../entities/delivery_address.dart';
import '../entities/map_place.dart';
import '../entities/tenant_location.dart';

abstract interface class MapRepository {
  Future<TenantMapResult> getTenants(TenantFilters filters);

  Future<TenantFilterOptions> getFilterOptions();

  Future<List<MapPlace>> searchPlaces(String query);

  /// `null` jika Nominatim tidak menemukan alamat di titik tersebut.
  Future<MapPlace?> reverseGeocode(LatLng point);

  Future<List<DeliveryAddress>> getAddresses();

  Future<DeliveryAddress> getAddress(int id);

  /// Membuat alamat baru jika [id] `null`, selain itu memperbarui alamat [id].
  Future<DeliveryAddress> saveAddress(DeliveryAddressDraft draft, {int? id});

  Future<void> deleteAddress(int id);

  Future<DeliveryAddress> setDefaultAddress(int id);

  /// `null` jika tenant belum mengatur lokasi usahanya.
  Future<TenantLocation?> getOwnTenantLocation();

  Future<TenantLocation> saveOwnTenantLocation(TenantLocationDraft draft);

  Future<void> deleteOwnTenantLocation();
}
