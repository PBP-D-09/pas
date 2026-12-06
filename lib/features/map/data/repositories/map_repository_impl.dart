import 'package:latlong2/latlong.dart';

import '../../domain/entities/delivery_address.dart';
import '../../domain/entities/map_place.dart';
import '../../domain/entities/tenant_location.dart';
import '../../domain/repositories/map_repository.dart';
import '../datasources/map_remote_data_source.dart';

class MapRepositoryImpl implements MapRepository {
  const MapRepositoryImpl(this.remoteDataSource);

  final MapRemoteDataSource remoteDataSource;

  @override
  Future<TenantMapResult> getTenants(TenantFilters filters) =>
      remoteDataSource.getTenants(filters);

  @override
  Future<TenantFilterOptions> getFilterOptions() =>
      remoteDataSource.getFilterOptions();

  @override
  Future<List<MapPlace>> searchPlaces(String query) =>
      remoteDataSource.searchPlaces(query);

  @override
  Future<MapPlace?> reverseGeocode(LatLng point) =>
      remoteDataSource.reverseGeocode(point);

  @override
  Future<List<DeliveryAddress>> getAddresses() =>
      remoteDataSource.getAddresses();

  @override
  Future<DeliveryAddress> getAddress(int id) => remoteDataSource.getAddress(id);

  @override
  Future<DeliveryAddress> saveAddress(DeliveryAddressDraft draft, {int? id}) =>
      remoteDataSource.saveAddress(draft, id: id);

  @override
  Future<void> deleteAddress(int id) => remoteDataSource.deleteAddress(id);

  @override
  Future<DeliveryAddress> setDefaultAddress(int id) =>
      remoteDataSource.setDefaultAddress(id);

  @override
  Future<TenantLocation?> getOwnTenantLocation() =>
      remoteDataSource.getOwnTenantLocation();

  @override
  Future<TenantLocation> saveOwnTenantLocation(TenantLocationDraft draft) =>
      remoteDataSource.saveOwnTenantLocation(draft);

  @override
  Future<void> deleteOwnTenantLocation() =>
      remoteDataSource.deleteOwnTenantLocation();
}
