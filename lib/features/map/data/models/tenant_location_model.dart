import 'package:latlong2/latlong.dart';

import '../../../../core/errors/app_failure.dart';
import '../../domain/entities/tenant_location.dart';
import 'json_reader.dart';

class TenantLocationModel extends TenantLocation {
  const TenantLocationModel({
    required super.id,
    required super.tenantId,
    required super.name,
    required super.address,
    required super.district,
    required super.city,
    required super.category,
    required super.categoryLabel,
    required super.point,
    required super.openingTime,
    required super.closingTime,
    required super.isOpenNow,
    required super.deliveryRadiusKm,
    required super.distanceKm,
    required super.photoUrl,
    required super.phoneNumber,
  });

  factory TenantLocationModel.fromJson(Object? value) {
    final json = JsonReader.of(value, 'lokasi tenan');
    final phone = json.optionalString('phone_number');
    return TenantLocationModel(
      id: json.integer('id'),
      tenantId: json.integer('tenant_id'),
      name: json.string('name'),
      address: json.string('address'),
      district: json.optionalString('district'),
      city: json.string('city'),
      category: json.string('category'),
      categoryLabel: json.string('category_label'),
      point: LatLng(json.number('latitude'), json.number('longitude')),
      openingTime: json.string('opening_time'),
      closingTime: json.string('closing_time'),
      isOpenNow: json.boolean('is_open_now'),
      deliveryRadiusKm: json.number('delivery_radius_km'),
      distanceKm: json.number('distance_km'),
      photoUrl: json.optionalString('photo_url'),
      phoneNumber: json.json.containsKey('phone_number') ? phone : null,
    );
  }

  static TenantMapResult resultFromJson(Object? value) {
    final json = JsonReader.of(value, 'peta tenan');
    final center = json.object('center');
    return TenantMapResult(
      center: LatLng(center.number('latitude'), center.number('longitude')),
      tenants: json.list('results').map(TenantLocationModel.fromJson).toList(),
    );
  }

  static const _invalidOptions = AppFailure(
    'Respons filter peta dari server tidak valid.',
  );

  static TenantFilterOptions optionsFromJson(Object? value) {
    final json = JsonReader.of(value, 'filter peta');
    return TenantFilterOptions(
      cities: [
        for (final city in json.list('cities'))
          city is String ? city : throw _invalidOptions,
      ],
      categories: json.list('categories').map((item) {
        final category = JsonReader.of(item, 'filter peta');
        return MapCategory(
          value: category.string('value'),
          label: category.string('label'),
        );
      }).toList(),
      radiusKm: [
        for (final radius in json.list('radius_km'))
          radius is int ? radius : throw _invalidOptions,
      ],
    );
  }

  static Map<String, Object?> draftToJson(TenantLocationDraft draft) => {
    'address': draft.address,
    'district': draft.district,
    'city': draft.city,
    'category': draft.category,
    'opening_time': draft.openingTime,
    'closing_time': draft.closingTime,
    'delivery_radius_km': draft.deliveryRadiusKm,
    'latitude': draft.point.latitude,
    'longitude': draft.point.longitude,
  };
}
