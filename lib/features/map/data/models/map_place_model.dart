import 'package:latlong2/latlong.dart';

import '../../domain/entities/map_place.dart';
import 'json_reader.dart';

class MapPlaceModel extends MapPlace {
  const MapPlaceModel({
    required super.name,
    required super.displayName,
    required super.point,
  });

  factory MapPlaceModel.fromJson(Object? value) {
    final json = JsonReader.of(value, 'pencarian alamat');
    return MapPlaceModel(
      name: json.string('name'),
      displayName: json.string('display_name'),
      point: LatLng(json.number('latitude'), json.number('longitude')),
    );
  }
}
