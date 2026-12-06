import '../entities/delivery_address.dart';
import '../repositories/map_repository.dart';

class GetAddresses {
  const GetAddresses(this.repository);

  final MapRepository repository;

  Future<List<DeliveryAddress>> call() => repository.getAddresses();
}

class GetAddress {
  const GetAddress(this.repository);

  final MapRepository repository;

  Future<DeliveryAddress> call(int id) => repository.getAddress(id);
}

class SaveAddress {
  const SaveAddress(this.repository);

  final MapRepository repository;

  Future<DeliveryAddress> call(DeliveryAddressDraft draft, {int? id}) =>
      repository.saveAddress(draft, id: id);
}

class DeleteAddress {
  const DeleteAddress(this.repository);

  final MapRepository repository;

  Future<void> call(int id) => repository.deleteAddress(id);
}

class SetDefaultAddress {
  const SetDefaultAddress(this.repository);

  final MapRepository repository;

  Future<DeliveryAddress> call(int id) => repository.setDefaultAddress(id);
}
