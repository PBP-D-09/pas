import '../../../accounts/domain/entities/account.dart';
import '../../../accounts/data/models/account_model.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../datasources/catalog_remote_data_source.dart';
import '../models/catalog_model.dart';

class CatalogRepositoryImpl implements CatalogRepository {
  CatalogRepositoryImpl(this.remoteDataSource)
      : model = AccountModel(remoteDataSource.apiClient.resolve('/'));

  final CatalogRemoteDataSource remoteDataSource;
  final AccountModel model;

  @override
  Future<Map<int, TenantProfile>> getTenants() async {
    final response = await remoteDataSource.getTenants();

	final data = (response as List<dynamic>)
      .cast<Map<String, dynamic>>();

  	return {
      for (final json in data)
      json['id'] as int: model.tenant(json),
  	};
  }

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
  Future<List<AllergenIngredient>> getAllergenIngredients() async {
    final response = await remoteDataSource.getAllergenIngredients();

    final data = response as List;

    return data.map((json) {
      final model = AllergenIngredientModel.fromJson(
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
    final response = await remoteDataSource.getMenuItem(
      tenantId,
      menuItemId,
    );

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
  Future<MenuCategory> getMenuCategory(int tenantId,int menuCategoryId) async {
    final response = await remoteDataSource.getMenuCategory(
      tenantId,
      menuCategoryId,
    );

    return MenuCategoryModel.fromJson(
      Map<String, dynamic>.from(response as Map),
    ).toEntity();
  }

  @override
  Future<MenuItem> createMenuItem({
    required int tenantId,
    required String name,
    required String description,
    required int price,
    required bool vegetarian,
    required int? category,
    required String? allergenInfo,
    required String token
  }) async {
    final data = {
      'tenantId': tenantId,
      'name': name,
      'description': description,
      'price': price,
      'vegetarian': vegetarian,
      'category': category,
      'allergen_info': allergenInfo,
    };

    final response = await remoteDataSource.createMenuItem(
      data,
      token: token,
    );

    return MenuItemModel.fromJson(
      Map<String, dynamic>.from(response as Map),
    ).toEntity();
  }

  @override
  Future<MenuCategory> createMenuCategory({
    required int tenantId,
    required String name,
    required String token,
  }) async {
    final data = {
      'tenantId': tenantId,
      'name': name,
    };

    final response = await remoteDataSource.createMenuCategory(
      data,
      token: token,
    );

    return MenuCategoryModel.fromJson(
      Map<String, dynamic>.from(response as Map),
    ).toEntity();
  }

  @override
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
  }) async {
    final data = {
      'tenantId': tenantId,
      'name': name,
      'description': description,
      'price': price,
      'vegetarian': vegetarian,
      'category': category,
      'allergen_info': allergenInfo,
    };

    final response = await remoteDataSource.updateMenuItem(
      menuItemId,
      data,
      token: token,
    );

    return MenuItemModel.fromJson(
      Map<String, dynamic>.from(response as Map),
    ).toEntity();
  }

  @override
  Future<MenuCategory> updateMenuCategory({
    required int menuCategoryId,
    required int tenantId,
    required String name,
    required String token,
  }) async {
    final data = {
      'tenantId': tenantId,
      'name': name,
    };

    final response = await remoteDataSource.updateMenuCategory(
      menuCategoryId,
      data,
      token: token,
    );

    return MenuCategoryModel.fromJson(
      Map<String, dynamic>.from(response as Map),
    ).toEntity();
  }

  @override
  Future<void> deleteMenuItem({
    required String menuItemId,
    required String token,
  }) async {
    await remoteDataSource.deleteMenuItem(
      menuItemId,
      token: token,
    );
  }

  @override
  Future<void> deleteMenuCategory({
    required int menuCategoryId,
    required String token,
  }) async {
    await remoteDataSource.deleteMenuCategory(
      menuCategoryId,
      token: token,
    );
  }
}