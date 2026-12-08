import 'package:latlong2/latlong.dart';

import '../../domain/entities/delivery_address.dart';
import 'json_reader.dart';

class DeliveryAddressModel extends DeliveryAddress {
  const DeliveryAddressModel({
    required super.id,
    required super.label,
    required super.recipientName,
    required super.phoneNumber,
    required super.address,
    required super.landmark,
    required super.courierNote,
    required super.point,
    required super.isDefault,
  });

  factory DeliveryAddressModel.fromJson(Object? value) {
    final json = JsonReader.of(value, 'alamat');
    return DeliveryAddressModel(
      id: json.integer('id'),
      label: json.string('label'),
      recipientName: json.string('recipient_name'),
      phoneNumber: json.string('phone_number'),
      address: json.string('address'),
      landmark: json.optionalString('landmark'),
      courierNote: json.optionalString('courier_note'),
      point: LatLng(json.number('latitude'), json.number('longitude')),
      isDefault: json.boolean('is_default'),
    );
  }

  static Map<String, Object?> draftToJson(DeliveryAddressDraft draft) => {
    'label': draft.label,
    'recipient_name': draft.recipientName,
    'phone_number': draft.phoneNumber,
    'address': draft.address,
    'landmark': draft.landmark,
    'courier_note': draft.courierNote,
    'latitude': draft.point.latitude,
    'longitude': draft.point.longitude,
    'is_default': draft.isDefault,
  };
}
