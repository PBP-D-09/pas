import '../entities/tenant_location.dart';
import '../repositories/map_repository.dart';

class GetTenantLocations {
  const GetTenantLocations(this.repository);

  final MapRepository repository;

  Future<TenantMapResult> call(TenantFilters filters) =>
      repository.getTenants(filters);
}

class GetTenantFilterOptions {
  const GetTenantFilterOptions(this.repository);

  final MapRepository repository;

  Future<TenantFilterOptions> call() => repository.getFilterOptions();
}
