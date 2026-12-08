import '../../../accounts/domain/entities/account.dart';
import '../entities/catalog.dart';

abstract interface class CatalogRepository {
  Future<Map<int, TenantProfile>> getTenants();

  Future<List<TenantCuisine>> getTenantCuisines();
  
  Future<List<AllergenIngredient>> getAllergenIngredients();
  
  Future<List<MenuItem>> getMenuItems(int tenantId);
  
  Future<MenuItem> getMenuItem(int tenantId, String menuItemId);
  
  Future<List<MenuCategory>> getMenuCategories(int tenantId);
  
  Future<MenuCategory> getMenuCategory(int tenantId, int menuCategoryId);
  
  Future<MenuItem> createMenuItem({
    required int tenantId,
    required String name,
    required String description,
    required int price,
    required bool vegetarian,
    required int? category,
    required String? allergenInfo,
    required String token
  });

  Future<MenuCategory> createMenuCategory({
    required int tenantId,
    required String name,
    required String token,
  });

  
  Future<MenuItem> updateMenuItem({
    required String menuItemId,
    required int tenantId,
    required String name,
    required String description,
    required int price,
    required bool vegetarian,
    required int? category,
    required String? allergenInfo,
    required String token
  });

  Future<MenuCategory> updateMenuCategory({
    required int menuCategoryId,
    required int tenantId,
    required String name,
    required String token,
  });
  
  Future<void> deleteMenuItem({
    required String menuItemId,
    required String token,
  });
  
  Future<void> deleteMenuCategory({
    required int menuCategoryId,
    required String token,
  });
}
