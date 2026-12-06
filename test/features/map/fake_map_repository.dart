import 'package:latlong2/latlong.dart';
import 'package:sustainabowl_mobile/core/errors/app_failure.dart';
import 'package:sustainabowl_mobile/features/map/domain/entities/delivery_address.dart';
import 'package:sustainabowl_mobile/features/map/domain/entities/map_place.dart';
import 'package:sustainabowl_mobile/features/map/domain/entities/tenant_location.dart';
import 'package:sustainabowl_mobile/features/map/domain/repositories/map_repository.dart';

TenantLocation tenant({
  int id = 1,
  String name = 'Green Bowl',
  bool open = true,
  String? phone,
}) => TenantLocation(
  id: id,
  tenantId: id,
  name: name,
  address: 'Jl. Kenari No. $id',
  district: 'Salemba',
  city: 'Jakarta Pusat',
  category: 'healthy-bowl',
  categoryLabel: 'Healthy bowl',
  point: LatLng(-6.19 - id / 100, 106.85),
  openingTime: '08:00',
  closingTime: '21:00',
  isOpenNow: open,
  deliveryRadiusKm: 3,
  distanceKm: 1.2 * id,
  photoUrl: '',
  phoneNumber: phone,
);

DeliveryAddress address({
  int id = 1,
  String label = 'Rumah',
  bool main = true,
}) => DeliveryAddress(
  id: id,
  label: label,
  recipientName: 'Awiddy',
  phoneNumber: '081234567890',
  address: 'Jl. Margonda Raya No. $id',
  landmark: '',
  courierNote: '',
  point: const LatLng(-6.3682, 106.832),
  isDefault: main,
);

const filterOptions = TenantFilterOptions(
  cities: ['Depok', 'Jakarta Pusat'],
  categories: [
    MapCategory(value: 'healthy-bowl', label: 'Healthy bowl'),
    MapCategory(value: 'salad', label: 'Salad & wraps'),
  ],
  radiusKm: [1, 3, 5, 10],
);

/// Repository palsu di memori untuk tes provider dan widget.
class FakeMapRepository implements MapRepository {
  List<TenantLocation> tenants = [tenant(), tenant(id: 2, name: 'Salad Depok')];
  List<DeliveryAddress> addresses = [];
  TenantLocation? ownLocation;
  final List<TenantFilters> tenantQueries = [];
  final List<(DeliveryAddressDraft, int?)> savedAddresses = [];
  final List<TenantLocationDraft> savedLocations = [];
  AppFailure? saveFailure;

  @override
  Future<TenantMapResult> getTenants(TenantFilters filters) async {
    tenantQueries.add(filters);
    return TenantMapResult(
      center: filters.center ?? const LatLng(-6.175392, 106.827153),
      tenants: tenants,
    );
  }

  @override
  Future<TenantFilterOptions> getFilterOptions() async => filterOptions;

  @override
  Future<List<MapPlace>> searchPlaces(String query) async => [
    MapPlace(
      name: 'Margonda',
      displayName: 'Jl. Margonda Raya, Depok',
      point: const LatLng(-6.37, 106.83),
    ),
  ];

  @override
  Future<MapPlace?> reverseGeocode(LatLng point) async => MapPlace(
    name: 'Titik pin',
    displayName: 'Jl. Hasil Reverse No. 1, Depok',
    point: point,
  );

  @override
  Future<List<DeliveryAddress>> getAddresses() async => List.of(addresses);

  @override
  Future<DeliveryAddress> getAddress(int id) async =>
      addresses.firstWhere((item) => item.id == id);

  @override
  Future<DeliveryAddress> saveAddress(
    DeliveryAddressDraft draft, {
    int? id,
  }) async {
    if (saveFailure case final failure?) throw failure;
    savedAddresses.add((draft, id));
    return address(id: id ?? 99, label: draft.label, main: draft.isDefault);
  }

  @override
  Future<void> deleteAddress(int id) async =>
      addresses.removeWhere((item) => item.id == id);

  @override
  Future<DeliveryAddress> setDefaultAddress(int id) async {
    addresses = [
      for (final item in addresses)
        address(id: item.id, label: item.label, main: item.id == id),
    ];
    return addresses.firstWhere((item) => item.id == id);
  }

  @override
  Future<TenantLocation?> getOwnTenantLocation() async => ownLocation;

  @override
  Future<TenantLocation> saveOwnTenantLocation(
    TenantLocationDraft draft,
  ) async {
    savedLocations.add(draft);
    return ownLocation = tenant(name: 'Usaha Saya');
  }

  @override
  Future<void> deleteOwnTenantLocation() async => ownLocation = null;
}
