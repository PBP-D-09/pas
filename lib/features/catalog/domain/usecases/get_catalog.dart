import 'package:sustainabowl_mobile/features/accounts/domain/entities/account.dart';

import '../entities/catalog.dart';
import '../repositories/catalog_repository.dart';

class GetTenants {
  const GetTenants(this.repository);

  final CatalogRepository repository;

  Future<Map<int, TenantProfile>> call() {
    return repository.getTenants();
  }
}

class GetTenantCuisines {
  const GetTenantCuisines(this.repository);

  final CatalogRepository repository;

  Future<List<TenantCuisine>> call() => repository.getTenantCuisines();
}

class GetAllergenIngredients {
  const GetAllergenIngredients(this.repository);

  final CatalogRepository repository;

  Future<List<AllergenIngredient>> call() =>
      repository.getAllergenIngredients();
}

class GetMenuItems {
  const GetMenuItems(this.repository);

  final CatalogRepository repository;

  Future<List<MenuItem>> call(int tenantId) =>
      repository.getMenuItems(tenantId);
}

class GetMenuItem {
  const GetMenuItem(this.repository);

  final CatalogRepository repository;

  Future<MenuItem> call(int tenantId, String menuId) =>
      repository.getMenuItem(tenantId, menuId);
}

class GetMenuCategories {
  const GetMenuCategories(this.repository);

  final CatalogRepository repository;

  Future<List<MenuCategory>> call(int tenantId) =>
      repository.getMenuCategories(tenantId);
}

class GetMenuCategory {
  const GetMenuCategory(this.repository);

  final CatalogRepository repository;

  Future<MenuCategory> call(int tenantId, int categoryId) =>
      repository.getMenuCategory(tenantId, categoryId);
}
