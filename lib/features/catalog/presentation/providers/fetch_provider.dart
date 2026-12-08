import 'package:flutter/material.dart';
import '../../../accounts/domain/entities/account.dart';
import '../../domain/entities/catalog.dart';
import '../../domain/usecases/get_catalog.dart';

class CatalogFetchProvider extends ChangeNotifier {
  CatalogFetchProvider({
    required this.getTenants,
    required this.getTenantCuisines,
    required this.getAllergenIngredients,
    required this.getMenuItems,
    required this.getMenuItem,
    required this.getMenuCategories,
    required this.getMenuCategory,
  });

  // Use cases
  final GetTenants getTenants;
  final GetTenantCuisines getTenantCuisines;
  final GetAllergenIngredients getAllergenIngredients;
  final GetMenuItems getMenuItems;
  final GetMenuItem getMenuItem;
  final GetMenuCategories getMenuCategories;
  final GetMenuCategory getMenuCategory;

  // Data
  Map<int, TenantProfile> _tenants = {};
  List<TenantCuisine> _tenantCuisines = [];
  List<AllergenIngredient> _allergenIngredients = [];
  List<MenuItem> _menuItems = [];
  MenuItem? _selectedMenuItem;
  List<MenuCategory> _menuCategories = [];
  MenuCategory? _selectedMenuCategory;

  // Loading states
  bool _isLoadingTenants = false;
  bool _isLoadingTenantCuisines = false;
  bool _isLoadingAllergenIngredients = false;
  bool _isLoadingMenuItems = false;
  bool _isLoadingMenuItem = false;
  bool _isLoadingMenuCategories = false;
  bool _isLoadingMenuCategory = false;

  // Error messages
  String? _tenantsError;
  String? _tenantCuisinesError;
  String? _allergenIngredientsError;
  String? _menuItemsError;
  String? _menuItemError;
  String? _menuCategoriesError;
  String? _menuCategoryError;

  // Getters
  Map<int, TenantProfile> get tenants => _tenants;
  List<TenantCuisine> get tenantCuisines => _tenantCuisines;
  List<AllergenIngredient> get allergenIngredients =>
      _allergenIngredients;
  List<MenuItem> get menuItems => _menuItems;
  MenuItem? get selectedMenuItem => _selectedMenuItem;
  List<MenuCategory> get menuCategories => _menuCategories;
  MenuCategory? get selectedMenuCategory => _selectedMenuCategory;

  bool get isLoadingTenants => _isLoadingTenants;
  bool get isLoadingTenantCuisines => _isLoadingTenantCuisines;
  bool get isLoadingAllergenIngredients =>
      _isLoadingAllergenIngredients;
  bool get isLoadingMenuItems => _isLoadingMenuItems;
  bool get isLoadingMenuItem => _isLoadingMenuItem;
  bool get isLoadingMenuCategories => _isLoadingMenuCategories;
  bool get isLoadingMenuCategory => _isLoadingMenuCategory;

  String? get tenantsError => _tenantsError;
  String? get tenantCuisinesError => _tenantCuisinesError;
  String? get allergenIngredientsError => _allergenIngredientsError;
  String? get menuItemsError => _menuItemsError;
  String? get menuItemError => _menuItemError;
  String? get menuCategoriesError => _menuCategoriesError;
  String? get menuCategoryError => _menuCategoryError;
  
  // Fetch tenant
  Future<void> fetchTenants() async {
    _isLoadingTenants = true;
    _tenantsError = null;
    notifyListeners();

    try {
      _tenants = await getTenants.call();
    } catch (e) {
      _tenantsError = e.toString();
      rethrow;
    } finally {
      _isLoadingTenants = false;
      notifyListeners();
    }
  }  

  // Fetch tenant cuisines
  Future<void> fetchTenantCuisines() async {
    _isLoadingTenantCuisines = true;
    _tenantCuisinesError = null;
    notifyListeners();

    try {
      _tenantCuisines = await getTenantCuisines.call();
    } catch (e) {
      _tenantCuisinesError = e.toString();
      rethrow;
    } finally {
      _isLoadingTenantCuisines = false;
      notifyListeners();
    }
  }

  // Fetch allergen ingredients
  Future<void> fetchAllergenIngredients() async {
    _isLoadingAllergenIngredients = true;
    _allergenIngredientsError = null;
    notifyListeners();

    try {
      _allergenIngredients = await getAllergenIngredients.call();
    } catch (e) {
      _allergenIngredientsError = e.toString();
      rethrow;
    } finally {
      _isLoadingAllergenIngredients = false;
      notifyListeners();
    }
  }

  // Fetch menu items
  Future<void> fetchMenuItems(int tenantId) async {
    _isLoadingMenuItems = true;
    _menuItemsError = null;
    notifyListeners();

    try {
      _menuItems = await getMenuItems.call(tenantId);
    } catch (e) {
      _menuItemsError = e.toString();
      rethrow;
    } finally {
      _isLoadingMenuItems = false;
      notifyListeners();
    }
  }

  // Fetch one menu item
  Future<void> fetchMenuItem(int tenantId, String menuItemId) async {
    _isLoadingMenuItem = true;
    _menuItemError = null;
    notifyListeners();

    try {
      _selectedMenuItem =
          await getMenuItem.call(tenantId, menuItemId);
    } catch (e) {
      _menuItemError = e.toString();
      rethrow;
    } finally {
      _isLoadingMenuItem = false;
      notifyListeners();
    }
  }

  // Fetch menu categories
  Future<void> fetchMenuCategories(int tenantId) async {
    _isLoadingMenuCategories = true;
    _menuCategoriesError = null;
    notifyListeners();

    try {
      _menuCategories = await getMenuCategories.call(tenantId);
    } catch (e) {
      _menuCategoriesError = e.toString();
      rethrow;
    } finally {
      _isLoadingMenuCategories = false;
      notifyListeners();
    }
  }

  // Fetch one menu category
  Future<void> fetchMenuCategory(
    int tenantId,
    int categoryId,
  ) async {
    _isLoadingMenuCategory = true;
    _menuCategoryError = null;
    notifyListeners();

    try {
      _selectedMenuCategory =
          await getMenuCategory.call(tenantId, categoryId);
    } catch (e) {
      _menuCategoryError = e.toString();
      rethrow;
    } finally {
      _isLoadingMenuCategory = false;
      notifyListeners();
    }
  }
}