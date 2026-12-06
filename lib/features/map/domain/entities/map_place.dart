import 'package:latlong2/latlong.dart';

/// Hasil pencarian alamat Nominatim (diteruskan lewat server Django).
class MapPlace {
  const MapPlace({
    required this.name,
    required this.displayName,
    required this.point,
  });

  final String name;
  final String displayName;
  final LatLng point;
}
