import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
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

  // General data
  Map<int, TenantProfile> _tenants = {};
  List<TenantCuisine> _tenantCuisines = [];
  List<AllergenIngredient> _allergenIngredients = [];

  MenuItem? _selectedMenuItem;
  MenuCategory? _selectedMenuCategory;

  // Currently displayed tenant
  int? _activeTenantId;

  // Tenant-specific menu data
  final Map<int, List<MenuItem>> _menuItemsByTenant = {};
  final Map<int, List<MenuCategory>> _menuCategoriesByTenant = {};

  // Tenant-specific loading states
  final Map<int, bool> _loadingMenuItemsByTenant = {};
  final Map<int, bool> _loadingMenuCategoriesByTenant = {};

  // Tenant-specific errors
  final Map<int, String?> _menuItemsErrorsByTenant = {};
  final Map<int, String?> _menuCategoriesErrorsByTenant = {};

  // Request identifiers prevent older requests from overwriting newer ones.
  final Map<int, int> _menuItemsRequestIds = {};
  final Map<int, int> _menuCategoriesRequestIds = {};

  // General loading states
  bool _isLoadingTenants = false;
  bool _isLoadingTenantCuisines = false;
  bool _isLoadingAllergenIngredients = false;
  bool _isLoadingMenuItem = false;
  bool _isLoadingMenuCategory = false;

  // General errors
  String? _tenantsError;
  String? _tenantCuisinesError;
  String? _allergenIngredientsError;
  String? _menuItemError;
  String? _menuCategoryError;

  // Select the tenant whose menu is currently displayed.
  void setActiveTenant(int tenantId) {
    if (_activeTenantId == tenantId) return;

    _activeTenantId = tenantId;
    notifyListeners();
  }

  int? get activeTenantId => _activeTenantId;

  // General data getters
  Map<int, TenantProfile> get tenants => _tenants;

  List<TenantCuisine> get tenantCuisines => _tenantCuisines;
  List<AllergenIngredient> get allergenIngredients =>
      _allergenIngredients;
  List<MenuItem> get menuItems => _menuItems;
  MenuItem? get selectedMenuItem => _selectedMenuItem;

  MenuCategory? get selectedMenuCategory => _selectedMenuCategory;

  // Active tenant menu getters
  List<MenuItem> get menuItems =>
      _menuItemsByTenant[_activeTenantId] ?? const [];

  List<MenuCategory> get menuCategories =>
      _menuCategoriesByTenant[_activeTenantId] ?? const [];

  bool get isLoadingMenuItems =>
      _loadingMenuItemsByTenant[_activeTenantId] ?? false;

  bool get isLoadingMenuCategories =>
      _loadingMenuCategoriesByTenant[_activeTenantId] ?? false;

  String? get menuItemsError =>
      _menuItemsErrorsByTenant[_activeTenantId];

  String? get menuCategoriesError =>
      _menuCategoriesErrorsByTenant[_activeTenantId];

  // General loading getters
  bool get isLoadingTenants => _isLoadingTenants;

  bool get isLoadingTenantCuisines => _isLoadingTenantCuisines;
  bool get isLoadingAllergenIngredients =>
      _isLoadingAllergenIngredients;
  bool get isLoadingMenuItems => _isLoadingMenuItems;
  bool get isLoadingMenuItem => _isLoadingMenuItem;

  bool get isLoadingMenuCategory => _isLoadingMenuCategory;

  // General error getters
  String? get tenantsError => _tenantsError;

  String? get tenantCuisinesError => _tenantCuisinesError;

  String? get allergenIngredientsError => _allergenIngredientsError;

  String? get menuItemError => _menuItemError;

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

  // Fetch menu items for a particular tenant
  Future<void> fetchMenuItems(int tenantId) async {
    final requestId = (_menuItemsRequestIds[tenantId] ?? 0) + 1;
    _menuItemsRequestIds[tenantId] = requestId;

    _loadingMenuItemsByTenant[tenantId] = true;
    _menuItemsErrorsByTenant[tenantId] = null;
    notifyListeners();

    try {
      final result = await getMenuItems.call(tenantId);

      // Ignore an older request if a newer request has started.
      if (_menuItemsRequestIds[tenantId] == requestId) {
        _menuItemsByTenant[tenantId] = result;
      }
    } catch (e) {
      if (_menuItemsRequestIds[tenantId] == requestId) {
        _menuItemsErrorsByTenant[tenantId] = e.toString();
      }
      rethrow;
    } finally {
      if (_menuItemsRequestIds[tenantId] == requestId) {
        _loadingMenuItemsByTenant[tenantId] = false;
        notifyListeners();
      }
    }
  }

  // Fetch one menu item
  Future<void> fetchMenuItem(int tenantId, String menuItemId) async {
    _isLoadingMenuItem = true;
    _menuItemError = null;
    notifyListeners();

    try {
      _selectedMenuItem = await getMenuItem.call(tenantId, menuItemId);
    } catch (e) {
      _menuItemError = e.toString();
      rethrow;
    } finally {
      _isLoadingMenuItem = false;
      notifyListeners();
    }
  }

  // Fetch menu categories for a particular tenant
  Future<void> fetchMenuCategories(int tenantId) async {
    final requestId =
        (_menuCategoriesRequestIds[tenantId] ?? 0) + 1;
    _menuCategoriesRequestIds[tenantId] = requestId;

    _loadingMenuCategoriesByTenant[tenantId] = true;
    _menuCategoriesErrorsByTenant[tenantId] = null;
    notifyListeners();

    try {
      final result = await getMenuCategories.call(tenantId);

      if (_menuCategoriesRequestIds[tenantId] == requestId) {
        _menuCategoriesByTenant[tenantId] = result;
      }
    } catch (e) {
      if (_menuCategoriesRequestIds[tenantId] == requestId) {
        _menuCategoriesErrorsByTenant[tenantId] = e.toString();
      }
      rethrow;
    } finally {
      if (_menuCategoriesRequestIds[tenantId] == requestId) {
        _loadingMenuCategoriesByTenant[tenantId] = false;
        notifyListeners();
      }
    }
  }

  // Fetch one menu category
  Future<void> fetchMenuCategory(int tenantId, int categoryId) async {
    _isLoadingMenuCategory = true;
    _menuCategoryError = null;
    notifyListeners();

    try {
      _selectedMenuCategory = await getMenuCategory.call(tenantId, categoryId);
    } catch (e) {
      _menuCategoryError = e.toString();
      rethrow;
    } finally {
      _isLoadingMenuCategory = false;
      notifyListeners();
    }
  }
}
