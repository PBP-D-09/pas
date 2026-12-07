import '../../domain/entities/catalog.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../datasources/catalog_remote_data_source.dart';
import '../models/catalog_model.dart';

class CatalogRepositoryImpl implements CatalogRepository {
  const CatalogRepositoryImpl(this.remoteDataSource);

  final CatalogRemoteDataSource remoteDataSource;

  @override
  Future<List<TenantCuisine>> getTenantCuisines() async {
    final response = await remoteDataSource.getTenantCuisines();
  
    final data = response as List;

    return data.map((json) {
      final model = TenantCuisineModel.fromJson(
        Map<String, dynamic>.from(json as Map),
      );
      return model.toEntity();
    }).toList();
  }

  @override
  Future<List<TenantCuisine>> getAllergenIngredients() async {
    final response = await remoteDataSource.getAllergenIngredients();
  
    final data = response as List;

    return data.map((json) {
      final model = TenantCuisineModel.fromJson(
        Map<String, dynamic>.from(json as Map),
      );
      return model.toEntity();
    }).toList();
  }

  @override
  Future<List<MenuItem>> getMenuItems(int tenantId) async {
    final response = await remoteDataSource.getMenuItems(tenantId);

    final data = response as List;

    return data.map((json) {
      final model = MenuItemModel.fromJson(
        Map<String, dynamic>.from(json as Map),
      );
      return model.toEntity();
    }).toList();
  }

  @override
  Future<MenuItem> getMenuItem(int tenantId, String menuItemId) async {
    final response = await remoteDataSource.getMenuItem(tenantId,menuItemId);

    return MenuItemModel.fromJson(
      Map<String, dynamic>.from(response as Map),
    ).toEntity();
  }

  @override
  Future<List<MenuCategory>> getMenuCategories(int tenantId) async {
    final response = await remoteDataSource.getMenuCategories(tenantId);

    final data = response as List;

    return data.map((json) {
      final model = MenuCategoryModel.fromJson(
        Map<String, dynamic>.from(json as Map),
      );
      return model.toEntity();
    }).toList();
  }

  @override
  Future<MenuCategory> getMenuCategory(int tenantId, int id) async {
    final response = await remoteDataSource.getMenuCategories(tenantId);

    return MenuCategoryModel.fromJson(
      Map<String, dynamic>.from(response as Map)
    ).toEntity();
  }
}