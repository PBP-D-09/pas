import 'package:latlong2/latlong.dart';

import '../entities/map_place.dart';
import '../repositories/map_repository.dart';

class SearchPlaces {
  const SearchPlaces(this.repository);

  /// Sama dengan batas minimal di server (`PlaceSearchSerializer`).
  static const minLength = 3;

  final MapRepository repository;

  Future<List<MapPlace>> call(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < minLength) return const [];
    return repository.searchPlaces(trimmed);
  }
}

class ReverseGeocode {
  const ReverseGeocode(this.repository);

  final MapRepository repository;

  Future<MapPlace?> call(LatLng point) => repository.reverseGeocode(point);
}
