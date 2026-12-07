import '../entities/catalog.dart';
import '../repositories/catalog_repository.dart';

class CreateMenuItem {
  const CreateMenuItem(this.repository);

  final CatalogRepository repository;

  Future<MenuItem> call({
    required int tenantId,
    required String name,
    required String description,
    required int price,
    required bool vegetarian,
    int? category,
    String? allergenInfo,
    required String token,
  }) {
    return repository.createMenuItem(
      tenantId: tenantId,
      name: name,
      description: description,
      price: price,
      vegetarian: vegetarian,
      category: category,
      allergenInfo: allergenInfo,
      token: token,
    );
  }
}

class UpdateMenuItem {
  const UpdateMenuItem(this.repository);

  final CatalogRepository repository;

  Future<MenuItem> call({
    required String menuItemId,
    required int tenantId,
    required String name,
    required String description,
    required int price,
    required bool vegetarian,
    int? category,
    String? allergenInfo,
    required String token,
  }) {
    return repository.updateMenuItem(
      menuItemId: menuItemId,
      tenantId: tenantId,
      name: name,
      description: description,
      price: price,
      vegetarian: vegetarian,
      category: category,
      allergenInfo: allergenInfo,
      token: token,
    );
  }
}

class CreateMenuCategory {
  const CreateMenuCategory(this.repository);

  final CatalogRepository repository;

  Future<MenuCategory> call({
    required int tenantId,
    required String name,
    required String token,
  }) {
    return repository.createMenuCategory(
      tenantId: tenantId,
      name: name,
      token: token,
    );
  }
}

class UpdateMenuCategory {
  const UpdateMenuCategory(this.repository);

  final CatalogRepository repository;

  Future<MenuCategory> call({
    required int menuCategoryId,
    required int tenantId,
    required String name,
    required String token,
  }) {
    return repository.updateMenuCategory(
      menuCategoryId: menuCategoryId,
      tenantId: tenantId,
      name: name,
      token: token,
    );
  }
}

class DeleteMenuItem {
  const DeleteMenuItem(this.repository);

  final CatalogRepository repository;

  Future<void> call({
    required String menuItemId,
    required String token,
  }) {
    return repository.deleteMenuItem(
      menuItemId: menuItemId,
      token: token,
    );
  }
}

class DeleteMenuCategory {
  const DeleteMenuCategory(this.repository);

  final CatalogRepository repository;

  Future<void> call({
    required int menuCategoryId,
    required String token,
  }) {
    return repository.deleteMenuCategory(
      menuCategoryId: menuCategoryId,
      token: token,
    );
  }
}