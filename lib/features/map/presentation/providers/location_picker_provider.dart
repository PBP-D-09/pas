import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/entities/map_place.dart';
import '../../domain/repositories/map_repository.dart';
import '../../domain/usecases/search_places.dart';

/// State pemilih titik lokasi: pin di peta, pencarian, dan reverse geocode.
class LocationPickerProvider extends ChangeNotifier {
  LocationPickerProvider(MapRepository repository, {LatLng? initialPoint})
    : _search = SearchPlaces(repository),
      _reverse = ReverseGeocode(repository),
      point = initialPoint;

  final SearchPlaces _search;
  final ReverseGeocode _reverse;

  LatLng? point;
  List<MapPlace> results = const [];
  String? searchError;
  bool isSearching = false;
  bool isResolving = false;
  Timer? _debounce;
  int _searchRequest = 0;
  int _reverseRequest = 0;
  bool _disposed = false;

  /// Dipanggil setiap kali teks pencarian berubah; menunggu pengguna berhenti
  /// mengetik supaya tidak membanjiri Nominatim.
  void searchChanged(String query) {
    _debounce?.cancel();
    if (query.trim().length < SearchPlaces.minLength) {
      _searchRequest++;
      results = const [];
      searchError = null;
      isSearching = false;
      _notify();
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 500), () => search(query));
  }

  Future<void> search(String query) async {
    _debounce?.cancel();
    final request = ++_searchRequest;
    isSearching = true;
    searchError = null;
    _notify();
    try {
      final found = await _search(query);
      if (request != _searchRequest) return;
      results = found;
      if (found.isEmpty) searchError = 'Alamat tidak ditemukan.';
    } catch (error) {
      if (request == _searchRequest) searchError = error.toString();
    } finally {
      if (request == _searchRequest) {
        isSearching = false;
        _notify();
      }
    }
  }

  void clearResults() {
    _searchRequest++;
    results = const [];
    searchError = null;
    isSearching = false;
    _notify();
  }

  /// Memilih hasil pencarian: pin pindah ke titik tersebut.
  void choosePlace(MapPlace place) {
    point = place.point;
    clearResults();
  }

  /// Memindahkan pin, lalu mencari nama alamat di titik itu.
  /// Mengembalikan alamat hasil reverse geocode, atau `null`.
  Future<MapPlace?> pinAt(LatLng newPoint) async {
    point = newPoint;
    final request = ++_reverseRequest;
    isResolving = true;
    _notify();
    try {
      final place = await _reverse(newPoint);
      return request == _reverseRequest ? place : null;
    } catch (_) {
      // Pin tetap tersimpan walau nama alamat gagal didapat.
      return null;
    } finally {
      if (request == _reverseRequest) {
        isResolving = false;
        _notify();
      }
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}
