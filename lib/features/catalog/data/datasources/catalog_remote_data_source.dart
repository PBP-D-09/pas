import '../../../../core/network/http_api_client.dart';

class CatalogRemoteDataSource {
  const CatalogRemoteDataSource(this.apiClient);

  final HttpApiClient apiClient;

  static const _prefix = '/api/v1/catalog/';

  Future<Object?> getTenantCuisines() async {
    return await apiClient.get(
      '${_prefix}tenant-cuisine/',
    );
  }

  Future<Object?> getAllergenIngredients() async {
    return await apiClient.get(
      '${_prefix}allergen-ingredient/',
    );
  }

  Future<Object?> getMenuItems(int tenantId) async {
    return await apiClient.get(
      '${_prefix}tenants/$tenantId/menu-item/',
    );
  }

  Future<Object?> getMenuItem(int tenantId,String menuItemId) async {
    return await apiClient.get(
      '${_prefix}tenants/$tenantId/menu-item/$menuItemId/',
    );
  }

  Future<Object?> getMenuCategories(int tenantId) async {
    return await apiClient.get(
      '${_prefix}tenants/$tenantId/menu-category/',
    );
  }

  Future<Object?> getMenuCategory(int tenantId,String menuCategoryId) async {
    return await apiClient.get(
      '${_prefix}tenants/$tenantId/menu-category/$menuCategoryId/',
    );
  }
}