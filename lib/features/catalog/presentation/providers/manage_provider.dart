import 'package:flutter/material.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/usecases/manage_catalog.dart';

class CatalogManageProvider extends ChangeNotifier {
  CatalogManageProvider({
    required this.createMenuItem,
    required this.updateMenuItem,
    required this.createMenuCategory,
    required this.updateMenuCategory,
    required this.deleteMenuItem,
    required this.deleteMenuCategory,
  });

  // Use cases
  final CreateMenuItem createMenuItem;
  final UpdateMenuItem updateMenuItem;
  final CreateMenuCategory createMenuCategory;
  final UpdateMenuCategory updateMenuCategory;
  final DeleteMenuItem deleteMenuItem;
  final DeleteMenuCategory deleteMenuCategory;

  // Loading states
  bool _isCreatingMenuItem = false;
  bool _isUpdatingMenuItem = false;
  bool _isCreatingMenuCategory = false;
  bool _isUpdatingMenuCategory = false;
  bool _isDeletingMenuItem = false;
  bool _isDeletingMenuCategory = false;

  // Error message
  String? _errorMessage;

  // Getters
  bool get isCreatingMenuItem => _isCreatingMenuItem;
  bool get isUpdatingMenuItem => _isUpdatingMenuItem;
  bool get isCreatingMenuCategory => _isCreatingMenuCategory;
  bool get isUpdatingMenuCategory => _isUpdatingMenuCategory;
  bool get isDeletingMenuItem => _isDeletingMenuItem;
  bool get isDeletingMenuCategory => _isDeletingMenuCategory;

  String? get errorMessage => _errorMessage;

  // Create menu item
  Future<MenuItem> createMenuItemData({
    required int tenantId,
    required String name,
    required String description,
    required int price,
    required bool vegetarian,
    int? category,
    String? allergenInfo,
    required String token,
  }) async {
    _isCreatingMenuItem = true;
    _errorMessage = null;
    notifyListeners();

    try {
      return await createMenuItem.call(
        tenantId: tenantId,
        name: name,
        description: description,
        price: price,
        vegetarian: vegetarian,
        category: category,
        allergenInfo: allergenInfo,
        token: token,
      );
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _isCreatingMenuItem = false;
      notifyListeners();
    }
  }

  // Update menu item
  Future<MenuItem> updateMenuItemData({
    required String menuItemId,
    required int tenantId,
    required String name,
    required String description,
    required int price,
    required bool vegetarian,
    int? category,
    String? allergenInfo,
    required String token,
  }) async {
    _isUpdatingMenuItem = true;
    _errorMessage = null;
    notifyListeners();

    try {
      return await updateMenuItem.call(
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
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _isUpdatingMenuItem = false;
      notifyListeners();
    }
  }

  // Create menu category
  Future<MenuCategory> createMenuCategoryData({
    required int tenantId,
    required String name,
    required String token,
  }) async {
    _isCreatingMenuCategory = true;
    _errorMessage = null;
    notifyListeners();

    try {
      return await createMenuCategory.call(
        tenantId: tenantId,
        name: name,
        token: token,
      );
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _isCreatingMenuCategory = false;
      notifyListeners();
    }
  }

  // Update menu category
  Future<MenuCategory> updateMenuCategoryData({
    required int menuCategoryId,
    required int tenantId,
    required String name,
    required String token,
  }) async {
    _isUpdatingMenuCategory = true;
    _errorMessage = null;
    notifyListeners();

    try {
      return await updateMenuCategory.call(
        menuCategoryId: menuCategoryId,
        tenantId: tenantId,
        name: name,
        token: token,
      );
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _isUpdatingMenuCategory = false;
      notifyListeners();
    }
  }

  // Delete menu item
  Future<void> deleteMenuItemData({
    required String menuItemId,
    required String token,
  }) async {
    _isDeletingMenuItem = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await deleteMenuItem.call(
        menuItemId: menuItemId,
        token: token,
      );
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _isDeletingMenuItem = false;
      notifyListeners();
    }
  }

  // Delete menu category
  Future<void> deleteMenuCategoryData({
    required int menuCategoryId,
    required String token,
  }) async {
    _isDeletingMenuCategory = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await deleteMenuCategory.call(
        menuCategoryId: menuCategoryId,
        token: token,
      );
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _isDeletingMenuCategory = false;
      notifyListeners();
    }
  }
}