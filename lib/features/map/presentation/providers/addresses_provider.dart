import 'package:flutter/foundation.dart';

import '../../../../core/errors/app_failure.dart';
import '../../domain/entities/delivery_address.dart';
import '../../domain/repositories/map_repository.dart';
import '../../domain/usecases/manage_addresses.dart';

/// State daftar alamat pengiriman milik pelanggan.
class AddressesProvider extends ChangeNotifier {
  AddressesProvider(MapRepository repository)
    : _getAddresses = GetAddresses(repository),
      _deleteAddress = DeleteAddress(repository),
      _setDefault = SetDefaultAddress(repository);

  final GetAddresses _getAddresses;
  final DeleteAddress _deleteAddress;
  final SetDefaultAddress _setDefault;

  List<DeliveryAddress> addresses = const [];
  String? errorMessage;
  bool isLoading = false;
  bool loaded = false;

  /// Id alamat yang sedang dihapus atau dijadikan utama.
  int? busyId;
  bool _disposed = false;

  Future<void> load() async {
    if (_disposed) return;
    isLoading = true;
    errorMessage = null;
    _notify();
    try {
      addresses = await _getAddresses();
      loaded = true;
    } catch (error) {
      errorMessage = error.toString();
    } finally {
      isLoading = false;
      _notify();
    }
  }

  Future<void> delete(int id) => _mutate(id, () => _deleteAddress(id));

  Future<void> setDefault(int id) => _mutate(id, () => _setDefault(id));

  Future<void> _mutate(int id, Future<void> Function() action) async {
    if (busyId != null) {
      throw const AppFailure('Tunggu hingga perubahan sebelumnya selesai.');
    }
    busyId = id;
    _notify();
    try {
      await action();
      // Muat ulang dari server karena alamat utama bisa berpindah.
      addresses = await _getAddresses();
    } finally {
      busyId = null;
      _notify();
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
