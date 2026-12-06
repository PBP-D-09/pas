import '../entities/tenant_location.dart';
import '../repositories/map_repository.dart';

class GetOwnTenantLocation {
  const GetOwnTenantLocation(this.repository);

  final MapRepository repository;

  Future<TenantLocation?> call() => repository.getOwnTenantLocation();
}

class SaveOwnTenantLocation {
  const SaveOwnTenantLocation(this.repository);

  final MapRepository repository;

  Future<TenantLocation> call(TenantLocationDraft draft) =>
      repository.saveOwnTenantLocation(draft);
}

class DeleteOwnTenantLocation {
  const DeleteOwnTenantLocation(this.repository);

  final MapRepository repository;

  Future<void> call() => repository.deleteOwnTenantLocation();
}
