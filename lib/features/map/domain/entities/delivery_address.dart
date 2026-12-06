import 'package:latlong2/latlong.dart';

/// Alamat pengiriman milik pengguna yang sedang login.
class DeliveryAddress {
  const DeliveryAddress({
    required this.id,
    required this.label,
    required this.recipientName,
    required this.phoneNumber,
    required this.address,
    required this.landmark,
    required this.courierNote,
    required this.point,
    required this.isDefault,
  });

  final int id;
  final String label;
  final String recipientName;
  final String phoneNumber;
  final String address;
  final String landmark;
  final String courierNote;
  final LatLng point;
  final bool isDefault;

  DeliveryAddressDraft toDraft() => DeliveryAddressDraft(
    label: label,
    recipientName: recipientName,
    phoneNumber: phoneNumber,
    address: address,
    landmark: landmark,
    courierNote: courierNote,
    point: point,
    isDefault: isDefault,
  );
}

/// Isian formulir alamat sebelum dikirim ke server.
class DeliveryAddressDraft {
  const DeliveryAddressDraft({
    required this.label,
    required this.recipientName,
    required this.phoneNumber,
    required this.address,
    required this.landmark,
    required this.courierNote,
    required this.point,
    required this.isDefault,
  });

  final String label;
  final String recipientName;
  final String phoneNumber;
  final String address;
  final String landmark;
  final String courierNote;
  final LatLng point;
  final bool isDefault;
}
