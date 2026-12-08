import 'package:flutter/foundation.dart';

import '../../domain/entities/delivery_address.dart';
import '../../domain/entities/tenant_location.dart';
import '../../domain/repositories/map_repository.dart';
import '../../domain/usecases/get_tenant_locations.dart';
import '../../domain/usecases/manage_addresses.dart';

/// State halaman peta tenan: filter, pilihan filter, dan hasil dari server.
class MapProvider extends ChangeNotifier {
  MapProvider(MapRepository repository, {this.loadDefaultAddress = false})
    : _getTenants = GetTenantLocations(repository),
      _getOptions = GetTenantFilterOptions(repository),
      _getAddresses = GetAddresses(repository);

  final GetTenantLocations _getTenants;
  final GetTenantFilterOptions _getOptions;
  final GetAddresses _getAddresses;

  /// Hanya pelanggan yang login yang punya alamat utama.
  final bool loadDefaultAddress;

  TenantFilters filters = const TenantFilters();
  TenantFilterOptions? options;
  TenantMapResult? result;
  DeliveryAddress? defaultAddress;
  int? selectedTenantId;
  String? errorMessage;
  bool isLoading = false;
  bool _disposed = false;
  int _request = 0;

  List<TenantLocation> get tenants => result?.tenants ?? const [];

  TenantLocation? get selectedTenant {
    for (final tenant in tenants) {
      if (tenant.id == selectedTenantId) return tenant;
    }
    return null;
  }

  /// Memuat pilihan filter, alamat utama (jika ada), lalu daftar tenan.
  Future<void> start() async {
    await Future.wait([_loadOptions(), _loadDefaultAddress()]);
    await load();
  }

  Future<void> load() async {
    if (_disposed) return;
    final request = ++_request;
    isLoading = true;
    errorMessage = null;
    _notify();
    try {
      final loaded = await _getTenants(filters);
      if (request != _request || _disposed) return;
      result = loaded;
      if (selectedTenant == null) selectedTenantId = null;
    } catch (error) {
      if (request == _request) errorMessage = error.toString();
    } finally {
      if (request == _request) {
        isLoading = false;
        _notify();
      }
    }
  }

  Future<void> applyFilters(TenantFilters newFilters) {
    filters = newFilters;
    return load();
  }

  /// Mengurutkan jarak dari alamat utama pelanggan, atau mematikannya.
  Future<void> toggleDefaultAddressCenter() {
    final address = defaultAddress;
    if (filters.center != null || address == null) {
      return applyFilters(
        filters.copyWith(
          center: () => null,
          centerLabel: () => null,
          radiusKm: () => null,
        ),
      );
    }
    return applyFilters(
      filters.copyWith(
        center: () => address.point,
        centerLabel: () => address.label,
      ),
    );
  }

  void select(int? tenantId) {
    if (selectedTenantId == tenantId) return;
    selectedTenantId = tenantId;
    _notify();
  }

  Future<void> _loadOptions() async {
    try {
      options = await _getOptions();
    } catch (_) {
      // Pilihan filter tidak wajib: peta tetap bisa dipakai tanpa dropdown.
      options = null;
    }
  }

  Future<void> _loadDefaultAddress() async {
    if (!loadDefaultAddress) return;
    try {
      final addresses = await _getAddresses();
      defaultAddress = addresses.where((item) => item.isDefault).firstOrNull;
    } catch (_) {
      defaultAddress = null;
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
