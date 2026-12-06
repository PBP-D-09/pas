import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/map_place.dart';
import '../providers/location_picker_provider.dart';
import 'map_widgets.dart';

/// Kolom formulir untuk memilih titik lokasi: cari alamat, lalu geser pin
/// dengan mengetuk peta. Dipakai formulir alamat dan lokasi usaha tenant.
///
/// Butuh [LocationPickerProvider] di atasnya.
class LocationPicker extends StatefulWidget {
  const LocationPicker({
    super.key,
    required this.onPlaceResolved,
    this.errorText,
    this.radiusKm,
    this.height = 260,
  });

  /// Dipanggil dengan alamat hasil pencarian atau reverse geocode, untuk
  /// mengisi kolom alamat formulir.
  final void Function(MapPlace place) onPlaceResolved;
  final String? errorText;
  final double? radiusKm;
  final double height;

  @override
  State<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<LocationPicker> {
  final _mapController = MapController();
  final _search = TextEditingController();
  bool _mapReady = false;

  @override
  void dispose() {
    _search.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _moveTo(LatLng point) {
    if (_mapReady) _mapController.move(point, 16);
  }

  void _choose(LocationPickerProvider picker, MapPlace place) {
    picker.choosePlace(place);
    _search.clear();
    FocusScope.of(context).unfocus();
    _moveTo(place.point);
    widget.onPlaceResolved(place);
  }

  Future<void> _tap(LocationPickerProvider picker, LatLng point) async {
    final place = await picker.pinAt(point);
    if (place != null && mounted) widget.onPlaceResolved(place);
  }

  @override
  Widget build(BuildContext context) {
    final picker = context.watch<LocationPickerProvider>();
    final theme = Theme.of(context);
    final point = picker.point;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: 'Cari alamat',
            hintText: 'Contoh: Margonda Raya Depok',
            prefixIcon: const Icon(Icons.search),
            border: const OutlineInputBorder(),
            suffixIcon: picker.isSearching
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : null,
          ),
          onChanged: picker.searchChanged,
          onSubmitted: (query) {
            if (query.trim().length >= 3) picker.search(query);
          },
        ),
        if (picker.searchError case final message?)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 12),
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        if (picker.results.isNotEmpty)
          Card(
            margin: const EdgeInsets.only(top: 4),
            child: Column(
              children: [
                for (final place in picker.results)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.place_outlined),
                    title: Text(place.name),
                    subtitle: Text(
                      place.displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => _choose(picker, place),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(
                color: widget.errorText == null
                    ? theme.colorScheme.outlineVariant
                    : theme.colorScheme.error,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: SizedBox(
              height: widget.height,
              child: OsmMap(
                controller: _mapController,
                initialCenter: point ?? defaultMapCenter,
                initialZoom: point == null ? 12 : 16,
                onReady: () => _mapReady = true,
                onTap: (tapped) => _tap(picker, tapped),
                layers: [
                  if (point != null && widget.radiusKm != null)
                    deliveryRadiusLayer(context, point, widget.radiusKm!),
                  if (point != null)
                    MarkerLayer(
                      markers: [pinMarker(point, const MapPin(selected: true))],
                    ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 12),
          child: Text(
            widget.errorText ??
                (point == null
                    ? 'Ketuk peta untuk menaruh pin lokasi.'
                    : picker.isResolving
                    ? 'Mencari nama alamat di titik ini...'
                    : 'Titik: ${point.latitude.toStringAsFixed(6)}, '
                          '${point.longitude.toStringAsFixed(6)}'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: widget.errorText == null
                  ? theme.colorScheme.onSurfaceVariant
                  : theme.colorScheme.error,
            ),
          ),
        ),
      ],
    );
  }
}
