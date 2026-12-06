import 'package:latlong2/latlong.dart';

/// Lokasi tenan yang tampil di peta, dari `GET /api/v1/map/tenants/`.
class TenantLocation {
  const TenantLocation({
    required this.id,
    required this.tenantId,
    required this.name,
    required this.address,
    required this.district,
    required this.city,
    required this.category,
    required this.categoryLabel,
    required this.point,
    required this.openingTime,
    required this.closingTime,
    required this.isOpenNow,
    required this.deliveryRadiusKm,
    required this.distanceKm,
    required this.photoUrl,
    required this.phoneNumber,
  });

  final int id;
  final int tenantId;
  final String name;
  final String address;
  final String district;
  final String city;
  final String category;
  final String categoryLabel;
  final LatLng point;

  /// Jam dalam format `HH:mm`, sama seperti yang dikirim Django.
  final String openingTime;
  final String closingTime;
  final bool isOpenNow;
  final double deliveryRadiusKm;
  final double distanceKm;
  final String photoUrl;

  /// Hanya terisi jika request membawa token (pengguna sudah login).
  final String? phoneNumber;

  String get area =>
      [district, city].where((part) => part.isNotEmpty).join(', ');
}

/// Hasil daftar peta tenan beserta titik pusat perhitungan jarak.
class TenantMapResult {
  const TenantMapResult({required this.center, required this.tenants});

  final LatLng center;
  final List<TenantLocation> tenants;
}

/// Filter peta tenan. Nilai `null` berarti filter tidak dipakai.
class TenantFilters {
  const TenantFilters({
    this.query = '',
    this.city,
    this.category,
    this.openNow = false,
    this.radiusKm,
    this.center,
    this.centerLabel,
  });

  final String query;
  final String? city;
  final String? category;
  final bool openNow;
  final int? radiusKm;

  /// Titik pusat jarak, misalnya alamat utama pelanggan.
  final LatLng? center;
  final String? centerLabel;

  int get activeCount => [
    query.trim().isNotEmpty,
    city != null,
    category != null,
    openNow,
    radiusKm != null,
    center != null,
  ].where((active) => active).length;

  TenantFilters copyWith({
    String? query,
    String? Function()? city,
    String? Function()? category,
    bool? openNow,
    int? Function()? radiusKm,
    LatLng? Function()? center,
    String? Function()? centerLabel,
  }) => TenantFilters(
    query: query ?? this.query,
    city: city == null ? this.city : city(),
    category: category == null ? this.category : category(),
    openNow: openNow ?? this.openNow,
    radiusKm: radiusKm == null ? this.radiusKm : radiusKm(),
    center: center == null ? this.center : center(),
    centerLabel: centerLabel == null ? this.centerLabel : centerLabel(),
  );

  /// Query parameter untuk endpoint Django.
  Map<String, String> toQuery() => {
    if (query.trim().isNotEmpty) 'q': query.trim(),
    'city': ?city,
    'category': ?category,
    if (openNow) 'open_now': 'true',
    if (radiusKm != null) 'radius': '$radiusKm',
    if (center != null) ...{
      'lat': center!.latitude.toStringAsFixed(6),
      'lng': center!.longitude.toStringAsFixed(6),
    },
  };
}

class MapCategory {
  const MapCategory({required this.value, required this.label});

  final String value;
  final String label;
}

/// Pilihan isi filter dari `GET /api/v1/map/tenants/filters/`.
class TenantFilterOptions {
  const TenantFilterOptions({
    required this.cities,
    required this.categories,
    required this.radiusKm,
  });

  final List<String> cities;
  final List<MapCategory> categories;
  final List<int> radiusKm;

  String labelFor(String category) => categories
      .firstWhere(
        (item) => item.value == category,
        orElse: () => MapCategory(value: category, label: category),
      )
      .label;
}

/// Data yang dikirim tenant untuk membuat atau mengganti lokasi usahanya.
class TenantLocationDraft {
  const TenantLocationDraft({
    required this.address,
    required this.district,
    required this.city,
    required this.category,
    required this.openingTime,
    required this.closingTime,
    required this.deliveryRadiusKm,
    required this.point,
  });

  final String address;
  final String district;
  final String city;
  final String category;
  final String openingTime;
  final String closingTime;
  final double deliveryRadiusKm;
  final LatLng point;
}
