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

  // General data
  Map<int, TenantProfile> _tenants = {};
  List<TenantCuisine> _tenantCuisines = [];
  List<AllergenIngredient> _allergenIngredients = [];

  // Currently selected data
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

  // Request identifiers
  int _tenantsRequestId = 0;
  int _tenantCuisinesRequestId = 0;
  int _allergenIngredientsRequestId = 0;
  int _menuItemRequestId = 0;
  int _menuCategoryRequestId = 0;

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

  void setActiveTenant(int tenantId) {
    if (_activeTenantId == tenantId) return;

    _activeTenantId = tenantId;
    notifyListeners();
  }

  int? get activeTenantId => _activeTenantId;

  Map<int, TenantProfile> get tenants => _tenants;

  List<TenantCuisine> get tenantCuisines => _tenantCuisines;

  List<AllergenIngredient> get allergenIngredients =>
      _allergenIngredients;

  MenuItem? get selectedMenuItem => _selectedMenuItem;

  MenuCategory? get selectedMenuCategory => _selectedMenuCategory;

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

  bool get isLoadingTenants => _isLoadingTenants;

  bool get isLoadingTenantCuisines => _isLoadingTenantCuisines;

  bool get isLoadingAllergenIngredients =>
      _isLoadingAllergenIngredients;

  bool get isLoadingMenuItem => _isLoadingMenuItem;

  bool get isLoadingMenuCategory => _isLoadingMenuCategory;

  String? get tenantsError => _tenantsError;

  String? get tenantCuisinesError => _tenantCuisinesError;

  String? get allergenIngredientsError => _allergenIngredientsError;

  String? get menuItemError => _menuItemError;

  String? get menuCategoryError => _menuCategoryError;

  Future<void> fetchTenants() async {
    final requestId = ++_tenantsRequestId;

    _isLoadingTenants = true;
    _tenantsError = null;
    notifyListeners();

    try {
      final result = await getTenants.call();

      if (requestId == _tenantsRequestId) {
        _tenants = result;
      }
    } catch (e) {
      if (requestId == _tenantsRequestId) {
        _tenantsError = e.toString();
      }
    } finally {
      if (requestId == _tenantsRequestId) {
        _isLoadingTenants = false;
        notifyListeners();
      }
    }
  }

  Future<void> fetchTenantCuisines() async {
    final requestId = ++_tenantCuisinesRequestId;

    _isLoadingTenantCuisines = true;
    _tenantCuisinesError = null;
    notifyListeners();

    try {
      final result = await getTenantCuisines.call();

      if (requestId == _tenantCuisinesRequestId) {
        _tenantCuisines = result;
      }
    } catch (e) {
      if (requestId == _tenantCuisinesRequestId) {
        _tenantCuisinesError = e.toString();
      }
    } finally {
      if (requestId == _tenantCuisinesRequestId) {
        _isLoadingTenantCuisines = false;
        notifyListeners();
      }
    }
  }

  Future<void> fetchAllergenIngredients() async {
    final requestId = ++_allergenIngredientsRequestId;

    _isLoadingAllergenIngredients = true;
    _allergenIngredientsError = null;
    notifyListeners();

    try {
      final result = await getAllergenIngredients.call();

      if (requestId == _allergenIngredientsRequestId) {
        _allergenIngredients = result;
      }
    } catch (e) {
      if (requestId == _allergenIngredientsRequestId) {
        _allergenIngredientsError = e.toString();
      }
    } finally {
      if (requestId == _allergenIngredientsRequestId) {
        _isLoadingAllergenIngredients = false;
        notifyListeners();
      }
    }
  }

  Future<void> fetchMenuItems(int tenantId) async {
    final requestId = (_menuItemsRequestIds[tenantId] ?? 0) + 1;
    _menuItemsRequestIds[tenantId] = requestId;

    _loadingMenuItemsByTenant[tenantId] = true;
    _menuItemsErrorsByTenant[tenantId] = null;
    notifyListeners();

    try {
      final result = await getMenuItems.call(tenantId);

      if (_menuItemsRequestIds[tenantId] == requestId) {
        _menuItemsByTenant[tenantId] = result;
      }
    } catch (e) {
      if (_menuItemsRequestIds[tenantId] == requestId) {
        _menuItemsErrorsByTenant[tenantId] = e.toString();
      }
    } finally {
      if (_menuItemsRequestIds[tenantId] == requestId) {
        _loadingMenuItemsByTenant[tenantId] = false;
        notifyListeners();
      }
    }
  }

  Future<void> fetchMenuItem(int tenantId, String menuItemId) async {
    final requestId = ++_menuItemRequestId;

    _isLoadingMenuItem = true;
    _menuItemError = null;
    notifyListeners();

    try {
      final result = await getMenuItem.call(tenantId, menuItemId);

      if (requestId == _menuItemRequestId) {
        _selectedMenuItem = result;
      }
    } catch (e) {
      if (requestId == _menuItemRequestId) {
        _menuItemError = e.toString();
      }
    } finally {
      if (requestId == _menuItemRequestId) {
        _isLoadingMenuItem = false;
        notifyListeners();
      }
    }
  }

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
    } finally {
      if (_menuCategoriesRequestIds[tenantId] == requestId) {
        _loadingMenuCategoriesByTenant[tenantId] = false;
        notifyListeners();
      }
    }
  }

  Future<void> fetchMenuCategory(int tenantId, int categoryId) async {
    final requestId = ++_menuCategoryRequestId;

    _isLoadingMenuCategory = true;
    _menuCategoryError = null;
    notifyListeners();

    try {
      final result = await getMenuCategory.call(tenantId, categoryId);

      if (requestId == _menuCategoryRequestId) {
        _selectedMenuCategory = result;
      }
    } catch (e) {
      if (requestId == _menuCategoryRequestId) {
        _menuCategoryError = e.toString();
      }
    } finally {
      if (requestId == _menuCategoryRequestId) {
        _isLoadingMenuCategory = false;
        notifyListeners();
      }
    }
  }
}